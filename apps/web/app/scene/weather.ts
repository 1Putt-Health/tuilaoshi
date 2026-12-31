import { AdditiveBlending, BufferAttribute, BufferGeometry, NormalBlending, Points, ShaderMaterial } from "three";

/** What hangs in the air of each scene, in real depth: it streams past as you
    scroll and shifts as you move. */
export const kinds = { motes: 0, bubbles: 1, rain: 2, embers: 3, petals: 4, sand: 5 } as const;
export type Kind = keyof typeof kinds;

const vertex = /* glsl */ `
attribute vec4 seed;
uniform float time, kind, travel, view, tall, amount, gust;
varying float vFade, vTurn, vSeed;
void main() {
  vec3 p = seed.xyz;
  float t = time, s = seed.w, size = 0.05;
  if (kind < 0.5)      { p += vec3(t * 0.012, sin(t * 0.3 + s * 40.0) * 0.03, 0.0); size = 0.03 + 0.05 * s; }
  else if (kind < 1.5) { p += vec3(sin(t + s * 40.0) * 0.012, t * (0.05 + 0.08 * s), 0.0); size = 0.05 + 0.12 * s * s; }
  else if (kind < 2.5) { p += vec3(-t * 0.12, -t * (1.5 + s), 0.0); size = 0.55; }
  else if (kind < 3.5) { p += vec3(sin(t * 1.3 + s * 50.0) * 0.03 + t * 0.02, t * (0.09 + 0.2 * s), 0.0); size = 0.03 + 0.07 * s * s; }
  else if (kind < 4.5) { p += vec3(t * (0.04 + 0.03 * s) + sin(t * 0.8 + s * 30.0) * 0.03, -t * (0.05 + 0.05 * s), 0.0); size = 0.08 + 0.06 * s; }
  else                 { p += vec3(t * (0.35 + 0.5 * s), sin(t * 0.7 + s * 30.0) * 0.03, 0.0); size = 0.5; }
  p.z += travel;
  p = fract(p);
  vFade = step(fract(s * 7.31), amount) * smoothstep(0.0, 0.18, p.z) * smoothstep(1.0, 0.86, p.z);
  vTurn = t * (0.6 + s) + s * 30.0;
  vSeed = s;
  float z = mix(-9.0, -0.7, p.z);
  vec4 at = modelViewMatrix * vec4((p.x - 0.5) * -z * 1.5 * max(view, 0.8), (p.y - 0.5) * -z * 1.5, z, 1.0);
  gl_Position = projectionMatrix * at;
  gl_PointSize = min(size * (1.0 + gust) * tall / -at.z, 260.0);
}
`;

const fragment = /* glsl */ `
precision highp float;
uniform float kind;
uniform vec3 tint;
varying float vFade, vTurn, vSeed;
void main() {
  if (vFade < 0.01) discard;
  vec2 p = gl_PointCoord * 2.0 - 1.0; p.y = -p.y;
  float a = 0.0; vec3 c = tint;
  if (kind < 0.5) a = pow(max(0.0, 1.0 - length(p)), 2.0) * 0.5 * (0.6 + 0.4 * sin(vTurn));
  else if (kind < 1.5) {
    float r = length(p);
    a = smoothstep(1.0, 0.93, r) * (0.1 + 0.6 * smoothstep(0.6, 0.95, r)) + smoothstep(0.24, 0.0, length(p - vec2(-0.4, 0.42)));
    a *= 0.75;
  }
  else if (kind < 2.5) a = smoothstep(0.022, 0.0, abs(p.x + p.y * 0.08)) * smoothstep(1.0, 0.1, abs(p.y)) * 0.32;
  else if (kind < 3.5) {
    float r = length(p);
    a = pow(max(0.0, 1.0 - r), 2.2) + smoothstep(0.32, 0.2, r);
    c = mix(tint, vec3(1.0, 0.92, 0.6), smoothstep(0.5, 0.0, r)) * (0.75 + 0.25 * sin(vTurn * 5.0));
  }
  else if (kind < 4.5) {
    float s = sin(vTurn), k = cos(vTurn);
    p = mat2(k, s, -s, k) * p;
    p.x /= 0.25 + 0.75 * abs(cos(vTurn * 1.7));
    float r = length(p * vec2(1.55, 1.0) + vec2(0.0, 0.25 * p.x * p.x));
    a = smoothstep(0.86, 0.78, r) * 0.95;
    c = mix(tint, vec3(1.0, 0.95, 0.9), 0.5 * vSeed + 0.25 * p.y);
  }
  else a = smoothstep(0.035, 0.0, abs(p.y + 0.02 * sin(p.x * 5.0 + vSeed * 9.0))) * smoothstep(1.0, 0.0, abs(p.x)) * 0.5;
  gl_FragColor = vec4(c, a * vFade);
}
`;

export class Weather {
  readonly points: Points<BufferGeometry, ShaderMaterial>;
  private readonly u = {
    time: { value: 0 }, kind: { value: 0 }, travel: { value: 0 }, view: { value: 1 }, tall: { value: 800 },
    amount: { value: 1 }, gust: { value: 0 }, tint: { value: [1, 1, 1] },
  };

  constructor(count: number) {
    const seeds = new Float32Array(count * 4).map(() => Math.random());
    const g = new BufferGeometry();
    g.setAttribute("position", new BufferAttribute(new Float32Array(count * 3), 3));
    g.setAttribute("seed", new BufferAttribute(seeds, 4));
    this.points = new Points(
      g,
      new ShaderMaterial({ uniforms: this.u, vertexShader: vertex, fragmentShader: fragment, transparent: true, depthTest: false, depthWrite: false }),
    );
    this.points.frustumCulled = false;
    this.points.renderOrder = 1;
  }

  /** `amount` is how much of it is in the air, 0 to 1; `gust` swells it. */
  set(kind: Kind, tint: readonly number[], amount: number, gust = 0) {
    this.u.kind.value = kinds[kind];
    this.u.tint.value = [...tint];
    this.u.amount.value = amount;
    this.u.gust.value = gust;
    this.points.material.blending = kind === "petals" || kind === "sand" ? NormalBlending : AdditiveBlending;
  }

  view(time: number, aspect: number, tall: number, travel: number) {
    this.u.time.value = time;
    this.u.view.value = aspect;
    this.u.tall.value = tall;
    this.u.travel.value = travel;
  }
}

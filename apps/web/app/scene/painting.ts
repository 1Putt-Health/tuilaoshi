import { Mesh, PlaneGeometry, type Texture, ShaderMaterial, Vector2 } from "three";
import { noise } from "./glsl";
import type { Layers } from "./textures";

/** One painting shown in depth: its place behind, its figures in front, and a
    small map of how near each part is. Two can be up at once, while one
    dissolves into the other like ink in water. */
const fragment = /* glsl */ `
precision highp float;
uniform sampler2D backA, frontA, depthA, backB, frontB, depthB;
uniform vec2 focusA, focusB, pan, wakeAt;
uniform float pushA, pushB, blend, time, view, wake, shimmerA, shimmerB;
varying vec2 vUv;
${noise}
const float SHAPE = 1.5;

vec3 painting(sampler2D back, sampler2D front, sampler2D depth, vec2 focus, float push, float shimmer) {
  vec2 cover = vec2(min(view / SHAPE, 1.0), min(SHAPE / view, 1.0)) * 0.93;
  vec2 mid = clamp(focus, cover * 0.5 + 0.03, 1.0 - cover * 0.5 - 0.03);
  vec2 at = mid + (vUv - 0.5) * cover;
  // The nearer a thing is, the more it moves with the viewer.
  vec2 q = at;
  for (int i = 0; i < 3; i++) {
    float near = texture2D(depth, q).r * 0.8;
    q = mid + (at - mid) / (1.0 + push * (0.05 + near)) + pan * (near - 0.1);
  }
  float ground = smoothstep(0.0, 0.25, texture2D(depth, q).r);
  vec2 wobble = vec2(sin(q.y * 90.0 + time * 1.7) + sin(q.y * 41.0 - time * 1.1), 0.0) * 0.0011;
  wobble += (vec2(vnoise(q * 14.0 + vec2(0.0, -time * 1.6)), vnoise(q * 14.0 + vec2(9.0, -time * 1.6))) - 0.5) * 0.004;
  q += wobble * shimmer * mix(0.35, 1.0, ground);
  vec3 c = texture2D(back, clamp(q, 0.002, 0.998)).rgb;
  vec2 f = at;
  for (int i = 0; i < 3; i++) {
    float near = 0.62 + texture2D(depth, f).g * 0.22;
    f = mid + (at - mid) / (1.0 + push * near) + pan * (near - 0.1);
  }
  f.x += sin(time * 0.9 + f.x * 5.0) * 0.0016 * smoothstep(0.1, 0.9, f.y);
  f.y += sin(time * 1.7 + f.x * 9.0) * 0.0011 * smoothstep(0.1, 0.7, f.y);
  vec4 fig = texture2D(front, f);
  if (f.x < 0.0 || f.x > 1.0 || f.y > 1.0) fig.a = 0.0;
  return mix(c, fig.rgb, fig.a);
}

void main() {
  vec2 p = vec2(vUv.x * view, vUv.y);
  vec3 c = blend < 1.0 ? painting(backA, frontA, depthA, focusA, pushA, shimmerA) : vec3(0.0);
  if (blend > 0.0) {
    vec3 next = painting(backB, frontB, depthB, focusB, pushB, shimmerB);
    float n = fbm(p * 2.6 + 3.0) * 0.75 + fbm(p * 11.0) * 0.16 + length(p - vec2(view * 0.5, 0.45)) * 0.32;
    float e = blend * 1.5 - 0.22 - n;
    c = mix(c, vec3(0.05, 0.06, 0.08), smoothstep(-0.13, -0.01, e) * 0.88);
    c = mix(c, next, smoothstep(-0.012, 0.03, e));
    c += vec3(1.0, 0.72, 0.3) * smoothstep(0.05, 0.0, abs(e - 0.012)) * 0.35 * smoothstep(0.0, 0.1, blend) * smoothstep(1.0, 0.8, blend);
  }
  if (wake < 1.0) {
    // Not yet written: only ink on paper. The colour runs out from the brush.
    float ink = dot(c, vec3(0.3, 0.55, 0.15));
    ink = smoothstep(0.02, 0.85, ink);
    float paper = 0.93 + 0.07 * fbm(p * 60.0);
    vec3 wash = mix(vec3(0.12, 0.14, 0.17), vec3(0.93, 0.9, 0.82), ink) * paper;
    float r = wake * 2.6 - distance(p, vec2(wakeAt.x * view, wakeAt.y)) - fbm(p * 4.0) * 0.5;
    float k = smoothstep(-0.02, 0.05, r);
    c = mix(wash, c, k);
    c += vec3(1.0, 0.8, 0.45) * smoothstep(0.09, 0.0, abs(r)) * 0.5 * step(0.001, wake);
  }
  gl_FragColor = vec4(c, 1.0);
}
`;

export class Painting {
  readonly mesh: Mesh<PlaneGeometry, ShaderMaterial>;
  private readonly u;

  constructor() {
    const none = { value: null as Texture | null };
    this.u = {
      backA: { ...none }, frontA: { ...none }, depthA: { ...none },
      backB: { ...none }, frontB: { ...none }, depthB: { ...none },
      focusA: { value: new Vector2(0.5, 0.5) }, focusB: { value: new Vector2(0.5, 0.5) },
      pan: { value: new Vector2() }, wakeAt: { value: new Vector2(0.5, 0.5) },
      pushA: { value: 0 }, pushB: { value: 0 }, blend: { value: 0 }, time: { value: 0 },
      view: { value: 1.5 }, wake: { value: 1 }, shimmerA: { value: 0 }, shimmerB: { value: 0 },
    };
    this.mesh = new Mesh(
      new PlaneGeometry(2, 2),
      new ShaderMaterial({
        uniforms: this.u,
        vertexShader: "varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }",
        fragmentShader: fragment,
        depthTest: false,
        depthWrite: false,
      }),
    );
    this.mesh.frustumCulled = false;
    this.mesh.renderOrder = 0;
  }

  /** `a` is up, `blend` (0 to 1) of the way to `b`. */
  show(a: Layers, pushA: number, b: Layers, pushB: number, blend: number) {
    const u = this.u;
    [u.backA.value, u.frontA.value, u.depthA.value] = [a.back, a.front, a.depth];
    [u.backB.value, u.frontB.value, u.depthB.value] = [b.back, b.front, b.depth];
    u.focusA.value.set(...a.focus);
    u.focusB.value.set(...b.focus);
    u.shimmerA.value = a.shimmer;
    u.shimmerB.value = b.shimmer;
    u.pushA.value = pushA;
    u.pushB.value = pushB;
    u.blend.value = blend;
  }

  view(time: number, aspect: number, panX: number, panY: number) {
    this.u.time.value = time;
    this.u.view.value = aspect;
    this.u.pan.value.set(panX, panY);
  }

  wake(amount: number, x: number, y: number) {
    this.u.wake.value = amount;
    this.u.wakeAt.value.set(x, y);
  }
}

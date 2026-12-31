import {
  BufferGeometry, Float32BufferAttribute, InstancedBufferAttribute, InstancedBufferGeometry, Mesh,
  PerspectiveCamera, PlaneGeometry, Scene, ShaderMaterial, Texture, Vector2, Vector3,
} from "three";
import depthPicture from "@/images/scene/monkey-depth.webp";
import monkeyLarge from "@/images/scene/monkey-large.webp";
import monkeyPicture from "@/images/scene/monkey.webp";
import sunPicture from "@/images/scene/sun.webp";
import { noise } from "./glsl";
import { texture } from "./textures";

const FOV = 32;
const ease = (t: number) => 1 - (1 - Math.min(1, Math.max(0, t))) ** 3;
const flat = "varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }";

const sky = /* glsl */ `
precision highp float;
uniform float time, view; uniform vec2 sun;
varying vec2 vUv;
${noise}
void main() {
  vec2 p = vec2(vUv.x * view, vUv.y);
  vec3 c = mix(vec3(0.72, 0.89, 0.87), vec3(0.41, 0.74, 0.76), smoothstep(0.0, 0.42, vUv.y));
  c = mix(c, vec3(0.22, 0.59, 0.64), smoothstep(0.35, 1.0, vUv.y));
  vec2 d = p - vec2(sun.x * view, sun.y);
  float r = length(d); vec2 a = d / max(r, 0.001);
  // Broad, slow brush strokes of light.
  float rays = vnoise(a * 4.0 + time * 0.04) * vnoise(a * 9.0 + 20.0 - time * 0.06);
  c += vec3(1.0, 0.86, 0.55) * (rays * 0.5 * smoothstep(1.5, 0.35, r) + 0.2 * smoothstep(0.85, 0.35, r));
  c += (fbm(p * vec2(2.0, 6.0) + vec2(time * 0.012, 0.0)) - 0.48) * 0.13;
  c += (fbm(p * 90.0) - 0.5) * 0.035;
  gl_FragColor = vec4(c, 1.0);
}`;

const sunDisc = /* glsl */ `
precision highp float;
uniform sampler2D map; uniform float time;
varying vec2 vUv;
void main() {
  vec2 p = (vUv - 0.5) * 2.7 + 0.5;
  float r = length(p - 0.5) * 2.0;
  vec4 c = texture2D(map, clamp(p, 0.0, 1.0));
  if (r > 1.0) c.a = 0.0;
  float glow = pow(smoothstep(1.7, 0.98, r), 2.6) * (0.62 + 0.06 * sin(time * 0.8));
  gl_FragColor = vec4(mix(vec3(1.0, 0.86, 0.56), c.rgb, c.a), max(c.a, glow));
}`;

const clouds = /* glsl */ `
precision highp float;
uniform float time, seed, wide, solid; uniform vec3 lit, shade, base;
varying vec2 vUv;
${noise}
void main() {
  vec2 p = vec2(vUv.x * wide + seed * 7.0 + time * 0.02, vUv.y * 2.4);
  p += (vec2(fbm(p * 3.0), fbm(p * 3.0 + 5.0)) - 0.5) * 0.22;
  vec4 c = vec4(lit, 0.0);
  // Three rows of round puffs, the nearest last, each lit from the sun's side.
  for (int row = 0; row < 3; row++) {
    float f = float(row), size = 1.0 - f * 0.12;
    vec2 q = vec2(p.x * (0.85 + f * 0.3) + f * 3.7, p.y);
    float i = floor(q.x), best = -1.0; vec2 n = vec2(0.0);
    for (int k = -1; k <= 1; k++) {
      float cell = i + float(k), h = hash(vec2(cell, seed + f * 9.0));
      vec2 at = vec2(cell + 0.5 + (h - 0.5) * 0.5, 0.95 - f * 0.42 + (hash(vec2(cell, seed + 4.0)) - 0.5) * 0.55);
      float r = (0.52 + 0.4 * h);
      vec2 d = (q - at) / r; float s = 1.0 - length(d);
      if (s > best) { best = s; n = d; }
    }
    float below = smoothstep(0.75 - f * 0.42, 0.5 - f * 0.42, p.y);
    float a = max(smoothstep(0.0, 0.035, best), below);
    float light = clamp(0.55 + 0.5 * n.y - 0.18 * n.x, 0.0, 1.0) * smoothstep(-0.1, 0.4, best + 0.3);
    light = mix(light, 0.25, below * 0.8);
    light = smoothstep(0.15, 0.85, light + (fbm(p * 9.0 + f) - 0.5) * 0.3);
    vec3 col = mix(shade, lit, light);
    c = mix(c, vec4(col, 1.0), a);
  }
  c.rgb = mix(c.rgb, base, smoothstep(0.42, 0.06, vUv.y) * solid);
  c.a *= mix(smoothstep(0.0, 0.3, vUv.y), 1.0, solid);
  gl_FragColor = c;
}`;

const monkeyVertex = /* glsl */ `
uniform sampler2D depth; uniform float time;
varying vec2 vUv; varying float vNear;
void main() {
  vUv = uv;
  vec3 p = position;
  vNear = texture2D(depth, uv).r;
  p.z += vNear * 0.34;
  // The wind is in the hair, and in the leaf that streams from the shoulder.
  float hair = pow(clamp((uv.y - 0.5) / 0.46, 0.0, 1.0), 1.6);
  float leaf = smoothstep(0.7, 1.0, uv.x) * smoothstep(0.32, 0.2, uv.y);
  float w = sin(time * 1.5 + uv.x * 5.0 - uv.y * 6.0) + 0.5 * sin(time * 2.7 + uv.x * 13.0);
  p.x += w * 0.011 * (hair + leaf * 0.3);
  p.y += cos(time * 1.9 + uv.x * 9.0) * 0.005 * (hair + leaf * 2.0);
  // Breathing.
  p.y += sin(time * 1.25) * 0.004 * smoothstep(0.0, 0.3, uv.y);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
}`;

const monkeyFragment = /* glsl */ `
precision highp float;
uniform sampler2D map; uniform vec2 look; uniform float time;
varying vec2 vUv; varying float vNear;
vec2 eye(vec2 uv, vec2 at, vec2 r) {
  float w = 1.0 - smoothstep(0.35, 1.0, length((uv - at) / r));
  return look * w;
}
void main() {
  vec2 uv = vUv - eye(vUv, vec2(0.326, 0.345), vec2(0.04, 0.05)) - eye(vUv, vec2(0.506, 0.357), vec2(0.054, 0.056));
  vec4 c = texture2D(map, uv);
  if (c.a < 0.01) discard;
  gl_FragColor = c;
}`;

const leafVertex = /* glsl */ `
attribute vec4 seed; attribute vec3 tint;
uniform float time, drop; uniform vec2 area;
varying vec3 vTint; varying float vLight;
mat3 turn(vec3 a, float t) {
  float c = cos(t), s = sin(t), o = 1.0 - c;
  return mat3(o*a.x*a.x+c, o*a.x*a.y+a.z*s, o*a.z*a.x-a.y*s, o*a.x*a.y-a.z*s, o*a.y*a.y+c, o*a.y*a.z+a.x*s, o*a.z*a.x+a.y*s, o*a.y*a.z-a.x*s, o*a.z*a.z+c);
}
void main() {
  float s = seed.w, t = time * (0.045 + 0.05 * s);
  vec3 at = fract(vec3(seed.x + t * 1.1, seed.y - t * 0.55 + 0.04 * sin(time + s * 30.0) + drop, seed.z));
  mat3 r = turn(normalize(vec3(s - 0.3, 0.8 - s, seed.x)), time * (0.7 + 1.4 * s) + s * 40.0);
  vec3 n = r * normalize(vec3(-position.x * 1.4, 0.0, 1.0));
  vLight = 0.72 + 0.4 * abs(dot(n, normalize(vec3(0.2, 0.7, 0.6))));
  vTint = tint;
  float z = mix(-700.0, 620.0, at.z);
  vec3 p = r * position * area.y * (0.017 + 0.014 * s) + vec3((at.x - 0.5) * area.x * 1.5, (at.y - 0.5) * area.y * 1.5, z);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
}`;
const leafFragment = "precision highp float; varying vec3 vTint; varying float vLight; void main() { gl_FragColor = vec4(vTint * vLight, 1.0); }";

function leaves(count: number) {
  // A leaf folded along its middle.
  const [xs, zs] = [[0, 0.3, 0.42, 0.32, 0], [0, 0.1, 0.14, 0.1, 0]];
  const at: number[] = [];
  const v = (i: number, side: number) => [side * xs[i], i * 0.5 - 1, zs[i] - (i - 2) ** 2 * 0.07];
  const mid = (i: number) => [0, i * 0.5 - 1, -((i - 2) ** 2) * 0.07];
  for (const side of [-1, 1])
    for (let i = 0; i < 4; i++) at.push(...mid(i), ...v(i, side), ...v(i + 1, side), ...mid(i), ...v(i + 1, side), ...mid(i + 1));
  const leaf = new BufferGeometry().setAttribute("position", new Float32BufferAttribute(at, 3));
  const g = new InstancedBufferGeometry();
  g.setAttribute("position", leaf.getAttribute("position"));
  g.instanceCount = count;
  const tints = [[0.45, 0.66, 0.2], [0.3, 0.55, 0.22], [0.98, 0.76, 0.3], [0.9, 0.5, 0.2]];
  g.setAttribute("seed", new InstancedBufferAttribute(new Float32Array(count * 4).map(() => Math.random()), 4));
  g.setAttribute("tint", new InstancedBufferAttribute(new Float32Array(Array.from({ length: count }, (_, i) => tints[i % 4]).flat()), 3));
  return g;
}

const picture = () => ({ value: null as Texture | null });

/** The Monkey King in front of his sun. The scene is measured in pixels: at depth
    0 one unit is one pixel, so he stands exactly where the page put his picture. */
export class Hero {
  readonly scene = new Scene();
  readonly camera = new PerspectiveCamera(FOV, 1, 10, 9000);
  private readonly time = { value: 0 };
  private readonly skyU = { time: this.time, view: { value: 1 }, sun: { value: new Vector2(0.7, 0.5) } };
  private readonly sunU = { time: this.time, map: picture() };
  private readonly monkeyU = {
    time: this.time, map: picture(), depth: picture(), look: { value: new Vector2() },
  };
  private readonly leafU = { time: this.time, drop: { value: 0 }, area: { value: new Vector2(1, 1) } };
  private readonly sun: Mesh;
  private readonly monkey: Mesh;
  private since = -1;
  private gone = false;
  private readonly banks: { mesh: Mesh; z: number; drift: number; low: number; tall: number }[] = [];

  constructor() {
    const paint = (fragmentShader: string, uniforms: Record<string, { value: unknown }>, order: number, vertexShader = flat) => ({
      uniforms, vertexShader, fragmentShader, transparent: true, depthTest: false, depthWrite: false, order,
    });
    const add = (g: BufferGeometry, { order, ...m }: ReturnType<typeof paint>) => {
      const mesh = new Mesh(g, new ShaderMaterial(m));
      mesh.renderOrder = order;
      mesh.frustumCulled = false;
      this.scene.add(mesh);
      return mesh;
    };
    add(new PlaneGeometry(2, 2), paint(sky, this.skyU, 0, "varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }"));
    this.sun = add(new PlaneGeometry(1, 1), paint(sunDisc, this.sunU, 1));
    const bank = (z: number, order: number, low: number, tall: number, drift: number, lit: number[], shade: number[], solid = 0) => {
      const u = {
        time: this.time, seed: { value: order * 1.7 }, wide: { value: 4 }, solid: { value: solid },
        lit: { value: new Vector3(...lit) }, shade: { value: new Vector3(...shade) }, base: { value: new Vector3(0.992, 0.965, 0.894) },
      };
      this.banks.push({ mesh: add(new PlaneGeometry(1, 1), paint(clouds, u, order)), z, low, tall, drift });
    };
    bank(-900, 2, -0.1, 0.44, 0.75, [0.95, 0.98, 0.93], [0.56, 0.81, 0.82]);
    this.monkey = add(new PlaneGeometry(1, 1, 110, 110), {
      ...paint(monkeyFragment, this.monkeyU, 3, monkeyVertex), depthTest: true, depthWrite: true,
    });
    const swirl = add(leaves(46), paint(leafFragment, this.leafU, 4, leafVertex));
    (swirl.material as ShaderMaterial).side = 2;
    bank(160, 5, -0.17, 0.27, 1, [1, 0.99, 0.94], [0.7, 0.87, 0.85]);
    bank(420, 6, -0.17, 0.22, 1, [1, 0.985, 0.93], [0.85, 0.92, 0.87], 1);
  }

  async load() {
    const [map, depth, sun] = await Promise.all([texture(monkeyPicture.src), texture(depthPicture.src, false), texture(sunPicture.src)]);
    this.monkeyU.map.value = map;
    this.monkeyU.depth.value = depth;
    this.sunU.map.value = sun;
  }

  /** The same picture at twice the size, once it has come. */
  async sharpen() {
    const map = await texture(monkeyLarge.src);
    if (this.gone) return map.dispose();
    this.monkeyU.map.value?.dispose();
    this.monkeyU.map.value = map;
  }

  /** `art` is where the page has the picture, from the middle of the screen;
      `gone` is how far the section has scrolled away, 0 to 1. */
  update(time: number, w: number, h: number, art: { x: number; y: number; size: number }, gone: number, look: Vector2) {
    const d = h / 2 / Math.tan((FOV * Math.PI) / 360);
    this.time.value = time;
    this.camera.aspect = w / h;
    this.camera.position.set(look.x * d * 0.045, look.y * d * 0.03, d);
    this.camera.lookAt(0, 0, 0);
    this.camera.updateProjectionMatrix();

    // Until his picture has come there is only sky and cloud. Then the sun comes up, and he comes up out of the clouds.
    this.sun.visible = this.monkey.visible = !!this.monkeyU.map.value;
    if (this.sun.visible && this.since < 0) this.since = time;
    const up = this.sun.visible ? time - this.since : 0;
    const dawn = (1 - ease(up / 1.5)) * (h * 0.5 + art.y + art.size * 0.5);
    const below = (1 - ease((up - 0.15) / 1.4)) * (h * 0.5 + art.y + art.size * 0.5);

    const lag = gone * h;
    const put = (m: Mesh, x: number, y: number, sx: number, sy: number, z: number) => {
      const k = (d - z) / d;
      m.position.set(x * k, y * k, z);
      m.scale.set(sx * k, sy * k, 1);
    };
    const disc = art.size * 0.909 * 2.7;
    put(this.sun, art.x, art.y - lag * 0.42 - dawn, disc * (1 + gone * 0.35), disc * (1 + gone * 0.35), -700);
    const [cx, cy] = [(art.x + look.x * w * 0.01) / w + 0.5, (art.y - lag * 0.42 - dawn) / h + 0.5];
    this.skyU.sun.value.set(cx, cy);
    this.skyU.view.value = w / h;

    // A little larger than the picture, so its cut-off edges stay off the screen as he turns.
    const size = art.size * 1.07;
    this.monkey.scale.setScalar(size); // the mesh is one unit wide; its relief and sway are shares of that
    this.monkey.position.set(art.x + art.size * 0.012, art.y - art.size * 0.012 - gone * art.size * 0.1 - below, 0);
    this.monkey.rotation.set(-look.y * 0.1, look.x * 0.2, -look.x * 0.012);
    this.monkeyU.look.value.set(look.x * 0.0105, look.y * 0.007);

    for (const b of this.banks) {
      const wide = Math.max(w, h * 0.9) * 1.35;
      const tall = h * b.tall;
      put(b.mesh, 0, -h / 2 + h * b.low + tall / 2 + tall * 0.25 + lag * b.drift, wide, tall, b.z);
      (b.mesh.material as ShaderMaterial).uniforms.wide.value = (wide / tall) * 2.4 * 0.62;
    }
    this.leafU.area.value.set(w, h);
    this.leafU.drop.value = gone * 0.35;
  }

  dispose() {
    this.gone = true;
    this.scene.traverse((o) => {
      if (!(o instanceof Mesh)) return;
      o.geometry.dispose();
      (o.material as ShaderMaterial).dispose();
    });
    [this.monkeyU.map, this.monkeyU.depth, this.sunU.map].forEach((u) => u.value?.dispose());
  }
}

import { PerspectiveCamera, Scene, Vector2, WebGLRenderer } from "three";
import { words } from "@/lib/words";
import { Hero } from "./hero";
import { Painting } from "./painting";
import { chapter, forget, preferLarge } from "./textures";
import { Weather } from "./weather";
import { world } from "./world";

const ease = (t: number) => t * t * (3 - 2 * t);
const clamp = (t: number) => Math.max(0, Math.min(1, t));

/** A painting with its weather: the word scene has one, the road another. */
class Place {
  readonly scene = new Scene();
  readonly camera = new PerspectiveCamera(42, 1, 0.1, 30);
  readonly painting = new Painting();
  readonly weather: Weather;
  constructor(motes: number) {
    this.weather = new Weather(motes);
    this.scene.add(this.painting.mesh, this.weather.points);
  }
  view(time: number, w: number, h: number, tall: number, travel: number, look: Vector2) {
    this.painting.view(time, w / h, look.x * 0.014, look.y * 0.008);
    this.weather.view(time, w / h, tall, travel);
    this.camera.aspect = w / h;
    this.camera.position.set(look.x * 0.12, look.y * 0.07, 0);
    this.camera.updateProjectionMatrix();
  }
  dispose() {
    for (const o of [this.painting.mesh, this.weather.points]) {
      o.geometry.dispose();
      o.material.dispose();
    }
  }
}

/** Draws the page's 3D scenes on one canvas fixed behind it. Each scene shows
    only where its section is, so the sections in between slide over it. A section
    has a plain cover of its own until data-lit says its scene is drawn. Returns
    what stops it. `ready` is called once the canvas can be shown. */
export async function start(canvas: HTMLCanvasElement, ready: () => void, lost: () => void): Promise<() => void> {
  const find = (s: string) => document.querySelector<HTMLElement>(s);
  const sections = { hero: find("[data-scene=hero]"), word: find("[data-scene=word]"), road: find("[data-scene=road]") };
  const art = find(".hero-art");
  const pad = find(".pad");
  const captions = [...document.querySelectorAll<HTMLElement>(".chapters li")];
  if (!sections.hero || !sections.word || !sections.road || !art) return () => {};

  const renderer = new WebGLRenderer({ canvas, antialias: true, powerPreference: "high-performance" });
  renderer.autoClear = false;
  renderer.setScissorTest(true);
  const small = Math.min(screen.width, screen.height) <= 760; // a phone, not a narrow window
  preferLarge(false);
  const hero = new Hero();
  const word = new Place(small ? 500 : 900);
  const road = new Place(small ? 500 : 900);

  let stopped = false;
  let arrived = false;
  const sharpen = () => void hero.sharpen().catch(() => {}); // the smaller one stays
  let frame = 0;
  let [w, h, ratio] = [0, 0, 0];
  let [sharp, least, large] = [1, 1, false];
  const size = () => {
    // The canvas is as tall as the screen ever gets, so a phone's address bar can come and go.
    const [nw, nh, nr] = [canvas.clientWidth, canvas.clientHeight, devicePixelRatio || 1];
    if (nw === w && nh === h && nr === ratio) return;
    [w, h, ratio] = [nw, nh, nr];
    // As sharp as the screen, up to 9 million pixels.
    sharp = Math.min(ratio, small ? 1.75 : 2, Math.max(1, Math.sqrt(9e6 / Math.max(1, w * h))));
    least = small ? 0.75 : Math.min(1, sharp);
    if (!large && !small && Math.max(w, h * 1.5) * sharp > 1700 && renderer.capabilities.maxTextureSize >= 4096) {
      large = true;
      preferLarge(true);
      if (arrived) sharpen();
    }
    fit();
  };
  const fit = () => {
    renderer.setPixelRatio(sharp);
    renderer.setSize(w, h, false);
  };

  const aim = new Vector2();
  const look = new Vector2();
  let moved = -1e9;
  const point = (e: PointerEvent) => {
    if (e.pointerType === "touch") return;
    aim.set((e.clientX / innerWidth) * 2 - 1, 1 - (e.clientY / innerHeight) * 2);
    moved = performance.now();
  };

  let [before, clock, slow, frames] = [performance.now(), 0, 0, 0];
  let [wake, wakeWord, blend, gust, strokes] = [0, 0, 1, 0, 0];
  let fromWord = 0;
  let shown = -1;

  const draw = (now: number) => {
    if (stopped) return;
    frame = requestAnimationFrame(draw);
    const past = now - before;
    before = now;
    const dt = Math.min(past / 1000, 0.05);
    clock += dt;
    // Too slow for this device: draw fewer pixels, down to a floor. Most frames must be
    // slow, not one long one, and the first two seconds, while things arrive, don't count.
    if (clock > 2) [slow, frames] = [slow + (past > 26 ? 1 : 0), frames + 1];
    if (frames === 60) {
      if (slow > 36 && sharp > least) {
        sharp = Math.max(least, sharp * 0.8);
        fit();
      }
      [slow, frames] = [0, 0];
    }
    size();

    // With no mouse to follow, he looks around by himself.
    if (now - moved > 6000) aim.set(Math.sin(clock * 0.45) * 0.55, Math.sin(clock * 0.31) * 0.3);
    look.lerp(aim, 1 - Math.exp(-dt * 4));

    const tall = innerHeight;
    const open = (el: HTMLElement) => {
      const r = el.getBoundingClientRect();
      const [top, bottom] = [Math.max(0, r.top), Math.min(tall, r.bottom)];
      if (bottom - top < 1) return null;
      renderer.setViewport(0, 0, w, h);
      renderer.setScissor(0, h - bottom, w, bottom - top);
      return r;
    };
    const lit = (el: HTMLElement, on = true) => {
      if (el.hasAttribute("data-lit") !== on) el.toggleAttribute("data-lit", on);
    };

    let r = open(sections.hero!);
    if (r) {
      const a = art.getBoundingClientRect();
      const at = { x: a.left + a.width / 2 - w / 2, y: h / 2 - (a.top + a.height / 2), size: a.width };
      hero.update(clock, w, h, at, clamp(-r.top / r.height), look);
      renderer.clear();
      renderer.render(hero.scene, hero.camera);
      lit(sections.hero!);
    }

    r = open(sections.word!);
    if (r || sections.word!.getBoundingClientRect().top < tall * 2.5) {
      if (world.word !== wakeWord) {
        // The old painting dissolves into the new one, still in ink.
        [fromWord, wakeWord, blend] = [wakeWord, world.word, 0];
      }
      const now = words[wakeWord];
      const next = chapter(now.chapter);
      const last = chapter(words[fromWord].chapter) ?? next;
      if (r && next && last) {
        blend = Math.min(1, blend + dt / 1.1);
        wake = world.written ? Math.min(1, wake + dt / 1.9) : Math.max(0, wake - dt * 2.5);
        if (world.strokes !== strokes) [strokes, gust] = [world.strokes, 1];
        gust *= Math.exp(-dt * 1.4);
        const p = pad?.getBoundingClientRect();
        word.painting.show(last, 0.06, next, 0.06 + ease(wake) * 0.1, ease(blend));
        word.painting.wake(wake, p ? (p.left + p.width / 2) / w : 0.5, p ? 1 - (p.top + p.height / 2) / h : 0.5);
        const wet = now.zh === "水";
        word.weather.set(wet ? "bubbles" : next.air, next.tint, clamp(gust * 0.35 + ease(wake) * 0.8), gust * 0.5);
        word.view(clock, w, h, h * sharp, clock * 0.02 + ease(wake) * 0.35, look);
        renderer.clear();
        renderer.render(word.scene, word.camera);
        lit(sections.word!);
      } else if (r) lit(sections.word!, false);
    }

    const box = sections.road!.getBoundingClientRect();
    r = open(sections.road!);
    if (r || (box.top < tall * 3 && box.bottom > 0)) {
      const last = captions.length - 1;
      const at = clamp(-box.top / Math.max(1, box.height - tall)) * (last + 1);
      const i = Math.min(last, Math.floor(at));
      const t = i === last ? 0 : ease(clamp((at - i - 0.62) / 0.38));
      const a = chapter(i + 1);
      const b = chapter(Math.min(last, i + 1) + 1);
      if (r && at - i > 0.25) chapter(Math.min(last, i + 2) + 1);
      const up = t > 0.5 && b ? i + 1 : i;
      if (up !== shown) {
        shown = up;
        captions.forEach((c, k) => c.toggleAttribute("data-up", k === up));
        document.querySelectorAll(".way a").forEach((c, k) => c.toggleAttribute("data-up", k === up));
      }
      if (r && !a) lit(sections.road!, false);
      if (r && a) {
        // The road goes in: each painting is walked into, then the next one opens.
        road.painting.show(a, 0.02 + (at - i) * 0.34, b ?? a, Math.max(0, at - i - 1) * 0.34 + 0.02, b ? t : 0);
        const air = up === i ? a : b!;
        road.weather.set(air.air, air.tint, clamp(1 - 2.2 * Math.min(t, 1 - t)));
        road.view(clock, w, h, h * sharp, at * 0.55, look);
        renderer.clear();
        renderer.render(road.scene, road.camera);
        lit(sections.road!);
      }
    }
  };

  const away = (e: Event) => {
    e.preventDefault();
    lost();
  };
  const hide = () => {
    cancelAnimationFrame(frame);
    if (!document.hidden && !stopped) {
      before = performance.now();
      frame = requestAnimationFrame(draw);
    }
  };
  const stop = () => {
    stopped = true;
    cancelAnimationFrame(frame);
    removeEventListener("pointermove", point);
    document.removeEventListener("visibilitychange", hide);
    canvas.removeEventListener("webglcontextlost", away);
    for (const el of Object.values(sections)) el?.removeAttribute("data-lit");
    hero.dispose();
    word.dispose();
    road.dispose();
    forget();
    renderer.dispose();
  };

  addEventListener("pointermove", point, { passive: true });
  document.addEventListener("visibilitychange", hide);
  canvas.addEventListener("webglcontextlost", away);
  draw(performance.now());
  ready();
  try {
    await hero.load();
  } catch (e) {
    stop();
    throw e;
  }
  arrived = true;
  if (large) sharpen();
  // The next two scenes, so they are there before the page is scrolled to them.
  chapter(words[0].chapter);
  chapter(1);
  return stop;
}

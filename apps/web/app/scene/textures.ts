import { LinearFilter, LinearMipmapLinearFilter, type Texture, TextureLoader } from "three";
import { chapterLayers } from "@/lib/layers";
import type { Kind } from "./weather";

export type Layers = {
  back: Texture; front: Texture; depth: Texture;
  focus: [number, number]; shimmer: number; air: Kind; tint: readonly number[];
};

const loader = new TextureLoader();

export async function texture(url: string, mipmaps = true): Promise<Texture> {
  const t = await loader.loadAsync(url);
  await (t.image as HTMLImageElement).decode().catch(() => {}); // off the main thread, so the scene doesn't stop for it
  t.generateMipmaps = mipmaps;
  t.minFilter = mipmaps ? LinearMipmapLinearFilter : LinearFilter;
  return t;
}

// Two large paintings are about 50 MB on the graphics card, so only the last few asked for stay there.
const KEEP = 6;
let large = false;
/** Whether the screen is large enough for the double-size paintings. One already
    here at the smaller size stays up until its larger one has come. */
export function preferLarge(on: boolean) {
  large = on;
}

const loaded = new Map<number, Layers>();
const loading = new Map<number, Promise<void>>();
const smaller = new Set<number>(); // loaded, but not at the larger size
const drop = (l: Layers) => [l.back, l.front, l.depth].forEach((t) => t.dispose());

/** A chapter's painting if it has arrived. Asking for it starts it loading. */
export function chapter(n: number): Layers | undefined {
  if ((!loaded.has(n) || (large && smaller.has(n))) && !loading.has(n)) {
    const big = large;
    const { back, front, depth, backLarge, frontLarge, ...rest } = chapterLayers[n - 1];
    loading.set(
      n,
      Promise.all([(big ? backLarge : back).src, (big ? frontLarge : front).src, depth.src].map((s) => texture(s, false))).then(
        ([b, f, d]) => {
          const old = loaded.get(n);
          loaded.set(n, { back: b, front: f, depth: d, ...rest });
          if (big) smaller.delete(n);
          else smaller.add(n);
          if (old) drop(old);
          loading.delete(n);
        },
        // A lost connection: ask again the next time it is wanted.
        () => void setTimeout(() => loading.delete(n), 4000),
      ),
    );
  }
  const layers = loaded.get(n);
  if (layers) {
    // The last asked for goes to the end; the one longest unasked for is let go.
    loaded.delete(n);
    loaded.set(n, layers);
    if (loaded.size > KEEP) {
      const [old, l] = loaded.entries().next().value!;
      loaded.delete(old);
      drop(l);
    }
  }
  return layers;
}

export function forget() {
  loaded.forEach(drop);
  loaded.clear();
  loading.clear();
  smaller.clear();
}

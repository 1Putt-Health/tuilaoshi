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
/** Whether the screen is large enough for the double-size paintings. */
export function preferLarge(on: boolean) {
  large = on;
}

const loaded = new Map<number, Layers>();
const loading = new Map<number, Promise<void>>();

/** A chapter's painting if it has arrived. Asking for it starts it loading. */
export function chapter(n: number): Layers | undefined {
  if (!loaded.has(n) && !loading.has(n)) {
    const { back, front, depth, backLarge, frontLarge, ...rest } = chapterLayers[n - 1];
    loading.set(
      n,
      Promise.all([(large ? backLarge : back).src, (large ? frontLarge : front).src, depth.src].map((s) => texture(s, false))).then(
        ([b, f, d]) => {
          loaded.set(n, { back: b, front: f, depth: d, ...rest });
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
      [l.back, l.front, l.depth].forEach((t) => t.dispose());
    }
  }
  return layers;
}

export function forget() {
  for (const l of loaded.values()) [l.back, l.front, l.depth].forEach((t) => t.dispose());
  loaded.clear();
  loading.clear();
}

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
  t.generateMipmaps = mipmaps;
  t.minFilter = mipmaps ? LinearMipmapLinearFilter : LinearFilter;
  return t;
}

const loaded = new Map<number, Layers>();
const loading = new Map<number, Promise<void>>();

/** A chapter's painting if it has arrived. Asking for it starts it loading. */
export function chapter(n: number): Layers | undefined {
  if (!loaded.has(n) && !loading.has(n)) {
    const { back, front, depth, ...rest } = chapterLayers[n - 1];
    loading.set(
      n,
      Promise.all([texture(back.src), texture(front.src), texture(depth.src, false)]).then(
        ([b, f, d]) => void loaded.set(n, { back: b, front: f, depth: d, ...rest }),
        // A lost connection: ask again the next time it is wanted.
        () => void setTimeout(() => loading.delete(n), 4000),
      ),
    );
  }
  return loaded.get(n);
}

export function forget() {
  for (const l of loaded.values()) [l.back, l.front, l.depth].forEach((t) => t.dispose());
  loaded.clear();
  loading.clear();
}

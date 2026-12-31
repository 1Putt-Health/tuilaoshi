"use client";

import { useEffect, useRef } from "react";
import { setMotion, useMotion } from "./useMotion";

/** The canvas behind the home page, and the button that stops it. */
export function Stage() {
  const on = useMotion();
  const canvas = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    if (!on || !canvas.current) return;
    const el = canvas.current;
    let left = false;
    let stop = () => {};
    const plain = () => setMotion(false, false);
    import("./engine")
      .then(({ start }) => start(el, () => void (document.documentElement.dataset.drawn = "yes"), plain))
      .then((s) => (left ? s() : (stop = s)))
      .catch(() => !left && plain());
    return () => {
      left = true;
      delete document.documentElement.dataset.drawn;
      stop();
    };
  }, [on]);

  return (
    <>
      {/* A canvas keeps its first WebGL context, so turning motion back on needs a new one. */}
      <canvas key={String(on)} ref={canvas} className="stage" aria-hidden="true" />
      <button type="button" className="motion" aria-pressed={on} onClick={() => setMotion(!on)}>
        3D: {on ? "on" : "off"}
      </button>
    </>
  );
}

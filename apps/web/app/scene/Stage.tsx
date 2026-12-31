"use client";

import { useEffect, useRef } from "react";
import { stopMotion, useMotion } from "./useMotion";

/** The canvas behind the home page. */
export function Stage() {
  const on = useMotion();
  const canvas = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    if (!on || !canvas.current) return;
    const el = canvas.current;
    let left = false;
    let stop = () => {};
    import("./engine")
      .then(({ start }) => start(el, () => void (document.documentElement.dataset.drawn = "yes"), stopMotion))
      .then((s) => (left ? s() : (stop = s)))
      .catch(() => !left && stopMotion());
    return () => {
      left = true;
      delete document.documentElement.dataset.drawn;
      stop();
    };
  }, [on]);

  return <canvas ref={canvas} className="stage" aria-hidden="true" />;
}

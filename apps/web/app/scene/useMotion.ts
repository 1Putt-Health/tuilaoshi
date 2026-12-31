import { useSyncExternalStore } from "react";

const listeners = new Set<() => void>();
const root = () => document.documentElement;

/** Falls back to the plain page, for when the scenes can't be drawn. */
export function stopMotion() {
  delete root().dataset.motion;
  listeners.forEach((l) => l());
}

function subscribe(l: () => void) {
  listeners.add(l);
  return () => void listeners.delete(l);
}

export function useMotion() {
  return useSyncExternalStore(subscribe, () => root().dataset.motion === "on", () => false);
}

import { useSyncExternalStore } from "react";

const listeners = new Set<() => void>();
const root = () => document.documentElement;

export function setMotion(on: boolean, remember = true) {
  if (on) root().dataset.motion = "on";
  else delete root().dataset.motion;
  if (remember)
    try {
      localStorage.setItem("motion", on ? "on" : "off");
    } catch {
      // Private browsing: it holds until the page is left.
    }
  listeners.forEach((l) => l());
}

function subscribe(l: () => void) {
  listeners.add(l);
  return () => void listeners.delete(l);
}

export function useMotion() {
  return useSyncExternalStore(subscribe, () => root().dataset.motion === "on", () => false);
}

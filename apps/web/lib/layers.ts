import type { StaticImageData } from "next/image";
import type { Kind } from "@/app/scene/weather";
import back1 from "@/images/scene/c1-back.webp";
import front1 from "@/images/scene/c1-front.webp";
import backLarge1 from "@/images/scene/c1-back-large.webp";
import frontLarge1 from "@/images/scene/c1-front-large.webp";
import depth1 from "@/images/scene/c1-depth.webp";
import back2 from "@/images/scene/c2-back.webp";
import front2 from "@/images/scene/c2-front.webp";
import backLarge2 from "@/images/scene/c2-back-large.webp";
import frontLarge2 from "@/images/scene/c2-front-large.webp";
import depth2 from "@/images/scene/c2-depth.webp";
import back3 from "@/images/scene/c3-back.webp";
import front3 from "@/images/scene/c3-front.webp";
import backLarge3 from "@/images/scene/c3-back-large.webp";
import frontLarge3 from "@/images/scene/c3-front-large.webp";
import depth3 from "@/images/scene/c3-depth.webp";
import back4 from "@/images/scene/c4-back.webp";
import front4 from "@/images/scene/c4-front.webp";
import backLarge4 from "@/images/scene/c4-back-large.webp";
import frontLarge4 from "@/images/scene/c4-front-large.webp";
import depth4 from "@/images/scene/c4-depth.webp";
import back5 from "@/images/scene/c5-back.webp";
import front5 from "@/images/scene/c5-front.webp";
import backLarge5 from "@/images/scene/c5-back-large.webp";
import frontLarge5 from "@/images/scene/c5-front-large.webp";
import depth5 from "@/images/scene/c5-depth.webp";
import back6 from "@/images/scene/c6-back.webp";
import front6 from "@/images/scene/c6-front.webp";
import backLarge6 from "@/images/scene/c6-back-large.webp";
import frontLarge6 from "@/images/scene/c6-front-large.webp";
import depth6 from "@/images/scene/c6-depth.webp";
import back7 from "@/images/scene/c7-back.webp";
import front7 from "@/images/scene/c7-front.webp";
import backLarge7 from "@/images/scene/c7-back-large.webp";
import frontLarge7 from "@/images/scene/c7-front-large.webp";
import depth7 from "@/images/scene/c7-depth.webp";
import back8 from "@/images/scene/c8-back.webp";
import front8 from "@/images/scene/c8-front.webp";
import backLarge8 from "@/images/scene/c8-back-large.webp";
import frontLarge8 from "@/images/scene/c8-front-large.webp";
import depth8 from "@/images/scene/c8-depth.webp";

/** A chapter's painting cut into its place and its figures, how near each part
    is, where to look when the screen is too narrow for all of it (from the bottom
    left), how much heat or water makes it shimmer, and what is in the air. The large
    ones are the same pictures at twice the size, for large screens. */
type Cut = {
  back: StaticImageData; front: StaticImageData; backLarge: StaticImageData; frontLarge: StaticImageData; depth: StaticImageData;
  focus: [number, number]; shimmer: number; air: Kind; tint: readonly number[];
};

export const chapterLayers: Cut[] = [
  { back: back1, front: front1, backLarge: backLarge1, frontLarge: frontLarge1, depth: depth1, focus: [0.32, 0.45], shimmer: 0.5, air: "motes", tint: [0.95, 1, 0.92] },
  { back: back2, front: front2, backLarge: backLarge2, frontLarge: frontLarge2, depth: depth2, focus: [0.55, 0.5], shimmer: 0.5, air: "bubbles", tint: [0.7, 1, 0.98] },
  { back: back3, front: front3, backLarge: backLarge3, frontLarge: frontLarge3, depth: depth3, focus: [0.48, 0.45], shimmer: 0, air: "rain", tint: [0.75, 0.82, 1] },
  { back: back4, front: front4, backLarge: backLarge4, frontLarge: frontLarge4, depth: depth4, focus: [0.5, 0.45], shimmer: 1, air: "embers", tint: [1, 0.45, 0.12] },
  { back: back5, front: front5, backLarge: backLarge5, frontLarge: frontLarge5, depth: depth5, focus: [0.45, 0.45], shimmer: 0.9, air: "motes", tint: [1, 1, 0.85] },
  { back: back6, front: front6, backLarge: backLarge6, frontLarge: frontLarge6, depth: depth6, focus: [0.48, 0.75], shimmer: 0, air: "petals", tint: [0.62, 0.72, 0.3] },
  { back: back7, front: front7, backLarge: backLarge7, frontLarge: frontLarge7, depth: depth7, focus: [0.4, 0.5], shimmer: 0, air: "petals", tint: [1, 0.72, 0.78] },
  { back: back8, front: front8, backLarge: backLarge8, frontLarge: frontLarge8, depth: depth8, focus: [0.53, 0.45], shimmer: 1.1, air: "sand", tint: [1, 0.9, 0.66] },
];

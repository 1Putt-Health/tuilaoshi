export type Word = { zh: string; py: string; en: string; did: string; chapter: number };

/** The words the home page lets you write, and the chapter each one wakes. */
export const words: Word[] = [
  { zh: "火", py: "huǒ", en: "fire", did: "The furnace is lit.", chapter: 4 },
  { zh: "风", py: "fēng", en: "wind", did: "The yellow wind blows.", chapter: 8 },
  { zh: "水", py: "shuǐ", en: "water", did: "The river wakes, and so does the dragon.", chapter: 5 },
];

import type { StaticImageData } from "next/image";
import c1 from "@/images/chapter-1.jpg";
import c2 from "@/images/chapter-2.jpg";
import c3 from "@/images/chapter-3.jpg";
import c4 from "@/images/chapter-4.jpg";
import c5 from "@/images/chapter-5.jpg";
import c6 from "@/images/chapter-6.jpg";
import c7 from "@/images/chapter-7.jpg";
import c8 from "@/images/chapter-8.jpg";

export type Chapter = { zh: string; py: string; en: string; picture: StaticImageData; alt: string };

// The chapters' own titles, as the game's map shows them.
export const chapters: Chapter[] = [
  { zh: "猴王出世", py: "Hóuwáng chūshì", en: "The Monkey King is born", picture: c1, alt: "Four young monkeys on a green hill below waterfalls, one with a leaf for a hat" },
  { zh: "龙宫取宝", py: "Lónggōng qǔ bǎo", en: "The Dragon King’s treasure", picture: c2, alt: "The Dragon King before his shell throne in the palace under the sea" },
  { zh: "天上的马", py: "Tiānshàng de mǎ", en: "The horses of heaven", picture: c3, alt: "The Monkey King in an official’s hat, arms wide, with the scribe and a white horse in the rain" },
  { zh: "大闹天宫", py: "Dà nào tiāngōng", en: "Havoc in heaven", picture: c4, alt: "The Monkey King among flames inside the furnace" },
  { zh: "收白龙马", py: "Shōu bái lóngmǎ", en: "The white dragon horse", picture: c5, alt: "A white dragon rising from a green river in front of the Monkey King" },
  { zh: "偷袈裟", py: "Tōu jiāshā", en: "The stolen robe", picture: c6, alt: "The Black Bear with his spear outside his cave" },
  { zh: "收猪八戒", py: "Shōu Zhū Bājiè", en: "Pigsy joins", picture: c7, alt: "Pigsy, the monk and the white horse by a well in a farmyard" },
  { zh: "黄风和沙河", py: "Huángfēng hé shāhé", en: "The yellow wind and the river of sand", picture: c8, alt: "Sandy, red-bearded, raising his staff over the river of sand" },
];

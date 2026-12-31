import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import Link from "next/link";
import "./globals.css";
import { motionScript } from "./scene/motion";

const latin = localFont({
  src: [
    { path: "../fonts/alegreya-500.woff2", weight: "500" },
    { path: "../fonts/alegreya-700.woff2", weight: "700" },
  ],
  variable: "--latin",
  // No system font here: a Mac's serif has Chinese and tone marks of its own, and would
  // draw them before the two fonts below get to. globals.css ends with the system ones.
  adjustFontFallback: false,
});
// Pinyin's tone marks (ǎ, ǐ, ǒ) are in Alegreya's extended set.
const pinyin = localFont({
  src: [
    { path: "../fonts/alegreya-ext-500.woff2", weight: "500" },
    { path: "../fonts/alegreya-ext-700.woff2", weight: "700" },
  ],
  variable: "--pinyin",
  adjustFontFallback: false,
  preload: false,
});
// Holds only the characters the site uses; scripts/font.py makes it.
const kai = localFont({ src: "../fonts/kai.woff2", variable: "--kai", adjustFontFallback: false });

const description =
  "A video game for iPhone and iPad that teaches you Mandarin. Play through the great Chinese stories in a painted 3D world, starting with Journey to the West.";

export const metadata: Metadata = {
  metadataBase: new URL("https://tuilaoshi.app"),
  title: { default: "推老师 TuiLaoShi: the video game that teaches you Mandarin", template: "%s | TuiLaoShi" },
  description,
  openGraph: { type: "website", siteName: "TuiLaoShi", description },
  twitter: { card: "summary_large_image" },
};

export const viewport: Viewport = { themeColor: "#41a1a9" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${latin.variable} ${pinyin.variable} ${kai.variable}`} suppressHydrationWarning>
      <body>
        <script dangerouslySetInnerHTML={{ __html: motionScript }} />
        <header className="top">
          <Link href="/" className="name">
            <span lang="zh-Hans">推老师</span> TuiLaoShi
          </Link>
          <nav aria-label="Site">
            <Link href="/#stories">Stories</Link>
            <Link href="/support">Support</Link>
          </nav>
        </header>
        {children}
        <footer className="foot">
          <p>
            <span lang="zh-Hans">推老师</span> (Tuī Lǎoshī), “the push teacher”. © 2026 Clint Johnson
          </p>
          <nav aria-label="Footer">
            <Link href="/support">Support</Link>
            <Link href="/privacy">Privacy policy</Link>
          </nav>
        </footer>
      </body>
    </html>
  );
}

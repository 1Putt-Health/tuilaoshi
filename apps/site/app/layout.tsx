import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import Link from "next/link";
import "./globals.css";

const latin = localFont({
  src: [
    { path: "../fonts/alegreya-500.woff2", weight: "500" },
    { path: "../fonts/alegreya-700.woff2", weight: "700" },
  ],
  variable: "--latin",
  fallback: ["Georgia", "serif"],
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
  "A painted 3D game that teaches Mandarin through the great Chinese stories, starting with Journey to the West. Hear a word, write it by hand, and use it to get through the scene.";

export const metadata: Metadata = {
  metadataBase: new URL("https://tuilaoshi.app"),
  title: { default: "推老师 TuiLaoShi: learn Mandarin through the great Chinese stories", template: "%s | TuiLaoShi" },
  description,
  openGraph: { type: "website", siteName: "TuiLaoShi", description },
  twitter: { card: "summary_large_image" },
};

export const viewport: Viewport = { themeColor: "#41a1a9" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${latin.variable} ${pinyin.variable} ${kai.variable}`}>
      <body>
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

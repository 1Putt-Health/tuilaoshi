import type { Metadata } from "next";
import Link from "next/link";
import { SUPPORT_EMAIL } from "@/lib/support";

export const metadata: Metadata = {
  title: "Support",
  description: "How to get help with TuiLaoShi.",
  alternates: { canonical: "/support" },
};

export default function Support() {
  return (
    <main className="paper">
      <h1>Support</h1>
      <p>
        Write to <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a> with a question, a problem or a mistake you found in the Chinese.
      </p>
      <h2>If something went wrong</h2>
      <p>These help us find it:</p>
      <ul>
        <li>your iPhone or iPad model and its iOS version</li>
        <li>the chapter or screen you were on</li>
        <li>what you expected, and what happened instead</li>
      </ul>
      <h2>Common questions</h2>
      <h3>Which kind of Chinese does it teach?</h3>
      <p>Mandarin, written in simplified characters, with pinyin.</p>
      <h3>Do I need a connection?</h3>
      <p>No. The chapters are inside the app, so they play offline.</p>
      <h3>Can two people play on one device?</h3>
      <p>Yes. Each player has a separate save.</p>
      <h3>What do you keep about me?</h3>
      <p>
        The <Link href="/privacy">privacy policy</Link> says so in full. To ask for a copy of your data or have it deleted, write to the address above.
      </p>
    </main>
  );
}

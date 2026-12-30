import Link from "next/link";

export default function NotFound() {
  return (
    <main className="paper">
      <h1>This page isn’t on the map</h1>
      <p>
        <Link href="/">Go to the first page</Link>, or <Link href="/support">ask for help</Link>.
      </p>
    </main>
  );
}

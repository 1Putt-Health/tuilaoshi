import { existsSync, readdirSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";

const root = fileURLToPath(new URL("..", import.meta.url));

describe("the website", () => {
  it("has the pages the App Store listing links to", () => {
    for (const page of ["", "support/", "privacy/"]) expect(existsSync(`${root}app/${page}page.tsx`)).toBe(true);
  });

  it("has every Chinese character it uses in its brush-style font (else run scripts/font.py)", () => {
    const sources = ["app", "lib"].flatMap((d) =>
      readdirSync(root + d, { recursive: true, encoding: "utf8" })
        .filter((f) => /\.tsx?$/.test(f))
        .map((f) => readFileSync(`${root}${d}/${f}`, "utf8")),
    );
    const policy = readFileSync(`${root}content/privacy-policy.md`, "utf8");
    const has = new Set(readFileSync(`${root}fonts/kai.txt`, "utf8"));
    const used = new Set([...sources, policy].join("").match(/\p{Script=Han}/gu));
    expect([...used].filter((c) => !has.has(c))).toEqual([]);
  });
});

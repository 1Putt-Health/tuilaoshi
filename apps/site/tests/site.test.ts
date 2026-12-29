import { readdirSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { policyHtml } from "@/lib/policy";

const root = fileURLToPath(new URL("..", import.meta.url));
const sources = ["app", "lib"].flatMap((d) =>
  readdirSync(root + d, { recursive: true, encoding: "utf8" })
    .filter((f) => /\.tsx?$/.test(f))
    .map((f) => readFileSync(`${root}${d}/${f}`, "utf8")),
);

describe("the privacy page", () => {
  it("shows the App Store's policy, whole and as HTML", () => {
    const text = readFileSync(`${root}../../ios/AppStore/privacy-policy.md`, "utf8");
    const html = policyHtml();
    expect(html).toContain("<h1>");
    expect(html.match(/<h2>/g)?.length).toBe(text.match(/^## /gm)?.length);
    expect(html).not.toMatch(/\*\*|^#/m);
  });
});

describe("the brush-style font", () => {
  it("holds every Chinese character the pages use (else run scripts/font.py)", () => {
    const has = new Set(readFileSync(`${root}fonts/kai.txt`, "utf8"));
    const used = new Set([...sources, policyHtml()].join("").match(/\p{Script=Han}/gu));
    expect([...used].filter((c) => !has.has(c))).toEqual([]);
  });
});

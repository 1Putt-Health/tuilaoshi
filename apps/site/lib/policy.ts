import { readFileSync } from "node:fs";
import { join } from "node:path";
import { marked } from "marked";

// The privacy policy has one text, ios/AppStore/privacy-policy.md. The page is
// made from it when the site is built, so an edit there is an edit here.
export function policyHtml(): string {
  const file = join(process.cwd(), "..", "..", "ios", "AppStore", "privacy-policy.md");
  return marked.parse(readFileSync(/* turbopackIgnore: true */ file, "utf8"), { async: false });
}

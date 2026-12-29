import type { Metadata } from "next";
import { policyHtml } from "@/lib/policy";

export const dynamic = "force-static";
export const metadata: Metadata = {
  title: "Privacy policy",
  description: "What the TuiLaoShi game keeps about you, and why.",
  alternates: { canonical: "/privacy" },
};

export default function Privacy() {
  // The text is our own file from this repository, not something a visitor sends.
  return <main className="paper" dangerouslySetInnerHTML={{ __html: policyHtml() }} />;
}

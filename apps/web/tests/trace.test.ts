import { describe, expect, it } from "vitest";
import { chapters } from "@/lib/chapters";
import { strokes } from "@/lib/strokes";
import { judge, type Point } from "@/lib/trace";
import { words } from "@/lib/words";

const shaky = (l: readonly Point[]): Point[] => l.map(([x, y], i) => [x + (i % 2 ? 45 : -45), y + 40]);

describe("writing a word on the home page", () => {
  it("has the strokes of every word it offers, and a painting for each to wake", () => {
    for (const w of words) {
      expect(strokes[w.zh].length).toBe(4);
      expect(chapters[w.chapter - 1]).toBeDefined();
    }
  });

  it("takes each stroke drawn a little off, as a finger would", () => {
    for (const w of words) for (const s of strokes[w.zh]) expect(judge(shaky(s.line), s.line)).toBe("good");
  });

  it("says when a stroke was drawn from its end", () => {
    for (const w of words) for (const s of strokes[w.zh]) expect(judge([...s.line].reverse(), s.line)).toBe("backwards");
  });

  it("refuses a tap, half a stroke, and another stroke of the same word", () => {
    const [, , down, across] = strokes["火"];
    expect(judge([down.line[0]], down.line)).toBe("off");
    expect(judge(down.line.slice(0, 5), down.line)).toBe("off");
    expect(judge(across.line, down.line)).toBe("off");
  });
});

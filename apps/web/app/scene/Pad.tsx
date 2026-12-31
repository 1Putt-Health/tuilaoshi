"use client";

import { type PointerEvent, useEffect, useRef, useState } from "react";
import { strokes } from "@/lib/strokes";
import { judge, type Point } from "@/lib/trace";
import { words } from "@/lib/words";
import { world } from "./world";

const path = (l: readonly Point[]) => l.map(([x, y], i) => `${i ? "L" : "M"}${x} ${y}`).join("");
const hints = { off: "Follow the pale stroke, from the dot.", backwards: "Right stroke, other way: start from the dot." };

/** Write a word with a finger or the mouse, and its painting comes to life. */
export function Pad() {
  const [word, setWord] = useState(0);
  const [done, setDone] = useState(0);
  const [line, setLine] = useState<Point[]>([]);
  const [hint, setHint] = useState<keyof typeof hints | null>(null);
  const [showing, setShowing] = useState(false);
  const svg = useRef<SVGSVGElement>(null);
  const w = words[word];
  const all = strokes[w.zh];
  const written = done === all.length;

  useEffect(() => {
    world.word = word;
    world.written = written;
    world.strokes = done;
  }, [word, written, done]);

  useEffect(() => {
    if (!showing || written) return;
    const t = setTimeout(() => setDone(done + 1), done ? 520 : 80);
    return () => clearTimeout(t);
  }, [showing, done, written]);

  const pick = (i: number) => {
    setWord(i);
    setDone(0);
    setLine([]);
    setHint(null);
    setShowing(false);
  };

  const at = (e: PointerEvent): Point => {
    const r = svg.current!.getBoundingClientRect();
    return [((e.clientX - r.left) / r.width) * 1024, 900 - ((e.clientY - r.top) / r.height) * 1024];
  };
  const down = (e: PointerEvent) => {
    if (written || showing || !e.isPrimary) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    setHint(null);
    setLine([at(e)]);
  };
  const move = (e: PointerEvent) => {
    if (line.length) setLine([...line, at(e)]);
  };
  const up = () => {
    if (!line.length) return;
    const how = judge(line, all[done].line);
    if (how === "good") setDone(done + 1);
    else setHint(how);
    setLine([]);
  };

  return (
    <div className="write" data-written={written || undefined}>
      <div className="words" role="group" aria-label="Pick a word">
        {words.map((x, i) => (
          <button key={x.zh} type="button" aria-pressed={i === word} onClick={() => pick(i)}>
            <span lang="zh-Hans">{x.zh}</span> {x.en}
          </button>
        ))}
      </div>
      <svg
        ref={svg}
        className="pad"
        viewBox="0 0 1024 1024"
        role="img"
        aria-label={`The character ${w.zh}, ${done} of ${all.length} strokes written`}
        onPointerDown={down}
        onPointerMove={move}
        onPointerUp={up}
        onPointerCancel={() => setLine([])}
      >
        <path className="grid" d="M512 0V1024M0 512H1024M0 0L1024 1024M1024 0L0 1024" />
        <g transform="translate(0 900) scale(1 -1)">
          {all.map((s, i) => (
            <path key={`${w.zh}${i}`} className={i === done ? "next" : "guide"} d={s.shape} />
          ))}
          {all.slice(0, done).map((s, i) => (
            <g key={`${w.zh}${i}`} clipPath={`url(#stroke-${word}-${i})`}>
              <clipPath id={`stroke-${word}-${i}`}>
                <path d={s.shape} />
              </clipPath>
              <path className="ink" pathLength={1} d={path(s.line)} />
            </g>
          ))}
          {!written && !line.length && <circle key={done} className="dot" cx={all[done].line[0][0]} cy={all[done].line[0][1]} r="30" />}
          {line.length > 0 && <path className="wet" d={path(line)} />}
        </g>
      </svg>
      <p className="said" role="status">
        {written ? (
          <>
            <b>
              <span lang="zh-Hans">{w.zh}</span> <span lang="zh-Latn">{w.py}</span>, {w.en}.
            </b>{" "}
            {w.did}
          </>
        ) : (
          (hint && hints[hint]) || `Write ${w.en}: ${done} of ${all.length} strokes.`
        )}
      </p>
      <div className="help">
        {written ? (
          <button type="button" onClick={() => pick((word + 1) % words.length)}>
            Write <span lang="zh-Hans">{words[(word + 1) % words.length].zh}</span>, {words[(word + 1) % words.length].en}
          </button>
        ) : (
          <button type="button" disabled={showing} onClick={() => setShowing(true)}>
            Write it for me
          </button>
        )}
      </div>
    </div>
  );
}

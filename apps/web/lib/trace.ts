export type Point = readonly [number, number];

const gap = (a: Point, b: Point) => Math.hypot(a[0] - b[0], a[1] - b[1]);

function toSegment(p: Point, a: Point, b: Point) {
  const [dx, dy] = [b[0] - a[0], b[1] - a[1]];
  const t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy || 1)));
  return gap(p, [a[0] + t * dx, a[1] + t * dy]);
}

const length = (l: readonly Point[]) => l.slice(1).reduce((sum, p, i) => sum + gap(l[i], p), 0);

const farthest = (from: readonly Point[], to: readonly Point[]) =>
  Math.max(...from.map((p) => Math.min(...to.slice(1).map((b, i) => toSegment(p, to[i], b)))));

/** Whether a drawn line follows a stroke. Kind to a finger on glass: it asks for
    the right place, direction and rough length, not for good handwriting. */
export function judge(drawn: readonly Point[], stroke: readonly Point[]): "good" | "backwards" | "off" {
  if (drawn.length < 2) return "off";
  const [start, end] = [stroke[0], stroke[stroke.length - 1]];
  const [from, to] = [drawn[0], drawn[drawn.length - 1]];
  const near = farthest(drawn, stroke) < 170 && farthest(stroke, drawn) < 230;
  if (!near || length(drawn) < length(stroke) * 0.5) return "off";
  if (gap(from, end) + gap(to, start) < gap(from, start) + gap(to, end)) return "backwards";
  return "good";
}

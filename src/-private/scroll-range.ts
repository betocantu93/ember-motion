/**
 * Whether a `useScroll` target offset maps onto a native ViewTimeline range,
 * so its progress values can be hardware accelerated.
 *
 * Ported from framer-motion's `render/dom/scroll/utils/offset-to-range.ts`
 * and `render/dom/scroll/offsets/*` (MIT, Copyright (c) 2018 Framer B.V.),
 * which the `motion` package doesn't export.
 */

type Edge = string | number;
type Intersection = `${Edge} ${Edge}`;
type ProgressIntersection = [number, number];
export type ScrollOffsetValue = Array<
  Edge | Intersection | ProgressIntersection
>;

const namedEdges: Record<string, number> = { start: 0, center: 0.5, end: 1 };

function resolveEdge(edge: Edge, length: number, inset = 0) {
  let delta = 0;
  if (typeof edge === 'string' && edge in namedEdges) edge = namedEdges[edge]!;

  if (typeof edge === 'string') {
    const asNumber = parseFloat(edge);
    if (edge.endsWith('px')) {
      delta = asNumber;
    } else if (edge.endsWith('%')) {
      edge = asNumber / 100;
    } else if (edge.endsWith('vw')) {
      delta = (asNumber / 100) * document.documentElement.clientWidth;
    } else if (edge.endsWith('vh')) {
      delta = (asNumber / 100) * document.documentElement.clientHeight;
    } else {
      edge = asNumber;
    }
  }

  if (typeof edge === 'number') delta = length * edge;

  return inset + delta;
}

function resolveOffset(
  offset: Edge | Intersection | ProgressIntersection,
  containerLength: number,
  targetLength: number,
  targetInset: number,
) {
  let definition: [Edge, Edge] = Array.isArray(offset) ? offset : [0, 0];

  if (typeof offset === 'number') {
    definition = [offset, offset];
  } else if (typeof offset === 'string') {
    offset = offset.trim();
    definition = offset.includes(' ')
      ? (offset.split(' ') as [Edge, Edge])
      : [offset, namedEdges[offset] !== undefined ? offset : '0'];
  }

  return (
    resolveEdge(definition[0], targetLength, targetInset) -
    resolveEdge(definition[1], containerLength)
  );
}

const ALL: ScrollOffsetValue = [
  [0, 0],
  [1, 1],
];

const toIntersection = (o: ScrollOffsetValue[number]) => {
  if (/v/u.test(o as string)) return [];
  const px = resolveOffset(o, 0, 0, 0);
  return [resolveOffset(o, 0, 1, 0) - px, px - resolveOffset(o, 1, 0, 0), px];
};

const toRange = ([t, c, px]: number[]) =>
  !px &&
  (c === 0 || c === 1) &&
  `${c ? 'entry' : 'exit'}-crossing ${t! * 100}%`;

/**
 * Whether `offset` has an equivalent ViewTimeline range.
 */
export function hasViewTimelineRange(offset: ScrollOffsetValue = ALL): boolean {
  if (offset.length !== 2) return false;
  const [start, end] = offset.map(toIntersection) as [number[], number[]];
  const a = end[0]! - start[0]!;
  const b = start[1]! - end[1]!;
  return Boolean(toRange(start) && toRange(end) && (a || b));
}

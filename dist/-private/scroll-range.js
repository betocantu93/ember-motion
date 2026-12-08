/**
 * Whether a `useScroll` target offset maps onto a native ViewTimeline range,
 * so its progress values can be hardware accelerated.
 *
 * Ported from framer-motion's `render/dom/scroll/utils/offset-to-range.ts`
 * and `render/dom/scroll/offsets/*` (MIT, Copyright (c) 2018 Framer B.V.),
 * which the `motion` package doesn't export.
 */

const namedEdges = {
  start: 0,
  center: 0.5,
  end: 1
};
function resolveEdge(edge, length, inset = 0) {
  let delta = 0;
  if (typeof edge === 'string' && edge in namedEdges) edge = namedEdges[edge];
  if (typeof edge === 'string') {
    const asNumber = parseFloat(edge);
    if (edge.endsWith('px')) {
      delta = asNumber;
    } else if (edge.endsWith('%')) {
      edge = asNumber / 100;
    } else if (edge.endsWith('vw')) {
      delta = asNumber / 100 * document.documentElement.clientWidth;
    } else if (edge.endsWith('vh')) {
      delta = asNumber / 100 * document.documentElement.clientHeight;
    } else {
      edge = asNumber;
    }
  }
  if (typeof edge === 'number') delta = length * edge;
  return inset + delta;
}
function resolveOffset(offset, containerLength, targetLength, targetInset) {
  let definition = Array.isArray(offset) ? offset : [0, 0];
  if (typeof offset === 'number') {
    definition = [offset, offset];
  } else if (typeof offset === 'string') {
    offset = offset.trim();
    definition = offset.includes(' ') ? offset.split(' ') : [offset, namedEdges[offset] !== undefined ? offset : '0'];
  }
  return resolveEdge(definition[0], targetLength, targetInset) - resolveEdge(definition[1], containerLength);
}
const ALL = [[0, 0], [1, 1]];
const toIntersection = o => {
  if (/v/u.test(o)) return [];
  const px = resolveOffset(o, 0, 0, 0);
  return [resolveOffset(o, 0, 1, 0) - px, px - resolveOffset(o, 1, 0, 0), px];
};
const toRange = ([t, c, px]) => !px && (c === 0 || c === 1) && `${c ? 'entry' : 'exit'}-crossing ${t * 100}%`;

/**
 * Whether `offset` has an equivalent ViewTimeline range.
 */
function hasViewTimelineRange(offset = ALL) {
  if (offset.length !== 2) return false;
  const [start, end] = offset.map(toIntersection);
  const a = end[0] - start[0];
  const b = start[1] - end[1];
  return Boolean(toRange(start) && toRange(end) && (a || b));
}

export { hasViewTimelineRange };
//# sourceMappingURL=scroll-range.js.map

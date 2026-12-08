/**
 * Whether a `useScroll` target offset maps onto a native ViewTimeline range,
 * so its progress values can be hardware accelerated.
 *
 * Ported from framer-motion's `render/dom/scroll/utils/offset-to-range.ts`
 * and `render/dom/scroll/offsets/*` (MIT, Copyright (c) 2018 Framer B.V.),
 * which the `motion` package doesn't export.
 */
type Edge = string | number;
type ProgressIntersection = [number, number];
export type ScrollOffsetValue = Array<Edge | ProgressIntersection>;
/**
 * Whether `offset` has an equivalent ViewTimeline range.
 */
export declare function hasViewTimelineRange(offset?: ScrollOffsetValue): boolean;
export {};
//# sourceMappingURL=scroll-range.d.ts.map
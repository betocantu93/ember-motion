/**
 * Ported from framer-motion src/components/Reorder/types.ts
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion (no Reorder.Board).
 */
import type { Box } from 'motion-utils';
export type ReorderAxis = 'x' | 'y' | 'xy';
export type Grab<T> = (element: Element, from?: T[]) => void;
export interface ElementRefObject<E extends Element = Element> {
    current: E | null;
}
export interface ItemData<T> {
    value: T;
    layout: Box;
    /**
     * Its element while it's mounted. A group keeps the data of unmounted
     * (e.g. virtualized) items while their values remain, so not the element
     * itself.
     */
    ref?: ElementRefObject;
}
//# sourceMappingURL=types.d.ts.map
import { type Point } from 'motion-utils';
import type { ItemData, ReorderAxis } from './types.ts';
export declare function checkReorder<T>(order: ItemData<T>[], value: T, offset: Point, velocity: Point, axis: ReorderAxis, direction?: 'ltr' | 'rtl'): ItemData<T>[];
/**
 * The index a key takes `order[index]` to, or -1 if there's nowhere to go,
 * `key` being its index in Up, Left, Down, Right, Home, End. Left and Right
 * go along the order (swapped in RTL). On the "xy" axis, Up and Down go to
 * the row above or below, to the item there nearest across. Home and End
 * go to either end.
 */
export declare function keyTarget<T>(order: ItemData<T>[], index: number, key: number, axis: ReorderAxis, isRTL: boolean): number;
//# sourceMappingURL=check-reorder.d.ts.map
import { type Box, type Point } from 'motion-utils';
import type { ElementRefObject, Grab, ItemData, ReorderAxis } from './types.ts';
export interface ReorderGroupArgs<V> {
    axis?: ReorderAxis;
    values: V[];
    onReorder: (newOrder: V[], moved: V) => void;
}
export declare class ReorderGroupContext<V = unknown> {
    /** The item focused last: the group's tab stop while it's in `values`. */
    private active?;
    private detectedAxis;
    readonly items: Map<V, ItemData<V>>;
    /** Each mounted item's element, for arrow keys to focus. */
    readonly elements: Map<V, ElementRefObject<HTMLElement>>;
    readonly groupRef: ElementRefObject;
    readonly hasReordered: {
        current: boolean;
    };
    private isReordering;
    /**
     * Set from a commit until it has rendered, while Glimmer may move the
     * focused item's element (which blurs it) to its new place.
     */
    isMoving: boolean;
    isDestroyed: boolean;
    private getArgs;
    constructor(getArgs: () => ReorderGroupArgs<V>);
    get values(): V[];
    get axis(): ReorderAxis;
    private get tabStop();
    isRendered: (value?: V) => boolean;
    /**
     * Whether an item is in the tab order. Only one in `values` is: the
     * last focused, or the first rendered.
     */
    isTabStop: (value: V) => boolean;
    /** Only values in `values` can be the tab stop. */
    setActive: (value: V | undefined) => void;
    /**
     * If the tab stop isn't rendered (e.g. it's virtualized), the first
     * rendered item takes its place. Items check again when they unmount.
     */
    checkTabStop: () => void;
    /** Check the tab stop once this render is done (React's useEffect). */
    scheduleCheckTabStop(): void;
    /**
     * After a render with new `values`: forget the data of values that have
     * gone, and allow the next reorder.
     */
    didRenderValues(): void;
    getOrder: () => ItemData<V>[];
    private isRTL;
    /**
     * Write the new order of the measured items back into the slots they
     * hold in `values`, leaving unmeasured (e.g. virtualized) values in place.
     */
    private commit;
    /**
     * React restores focus to an element it moves. Glimmer doesn't: moving the
     * focused item's element blurs it. So once the new order has rendered,
     * focus it again, and until then ignore its blur.
     */
    private keepFocus;
    /**
     * Space grabs and drops the item, arrows along `axis` move the grabbed
     * item one place, or a row in a grid (see keyTarget), or move focus that
     * way if it isn't grabbed. Home and End go to either end. Escape restores
     * the order in `from`, the values when it was grabbed. Keys from children
     * or with modifiers (Alt+Left etc.) are left alone.
     */
    onKeyDown: (event: KeyboardEvent, item: V, from: V[] | undefined, grab: Grab<V>) => void;
    registerItem: (value: V, layout: Box, ref?: ElementRefObject) => void;
    updateOrder: (item: V, offset: Point, velocity: Point) => void;
}
//# sourceMappingURL=group.d.ts.map
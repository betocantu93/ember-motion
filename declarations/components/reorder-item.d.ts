/**
 * Ported from framer-motion src/components/Reorder/Item.tsx
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import Component from '@glimmer/component';
import { type MotionValue, type PanInfo } from 'motion-dom';
import { type Box } from 'motion-utils';
import type { ReorderGroupContext } from '../-private/reorder/group.ts';
import type { ElementRefObject, Grab } from '../-private/reorder/types.ts';
import type { MotionProps } from '../-private/types.ts';
type DragHandler = (event: PointerEvent, info: PanInfo) => void;
export interface ReorderItemSignature<V = any> {
    Element: Element;
    Args: Omit<MotionProps, 'value' | 'layout'> & {
        /** The element to render. Defaults to `li`. */
        as?: string;
        /** The value in the group's `values` that this item represents. */
        value: V;
        /** `"position"` to only animate position changes. Defaults to `true`. */
        layout?: true | 'position';
        /** Overrides the item's place in the tab order. */
        tabIndex?: number;
        onDragStart?: DragHandler;
        onDrag?: DragHandler;
        onDragEnd?: DragHandler;
        /** Called before the item handles the key; can `preventDefault()` it. */
        onKeyDown?: (event: KeyboardEvent) => void;
        onFocus?: (event: FocusEvent) => void;
        onBlur?: (event: FocusEvent) => void;
    };
    Blocks: {
        default: [];
    };
}
/**
 * An item of a `<Reorder.Group>`, that can be dragged, or grabbed with
 * Space and moved with the arrow keys, to reorder the group's values.
 */
export default class ReorderItem<V = any> extends Component<ReorderItemSignature<V>> {
    group?: ReorderGroupContext<V>;
    ref: ElementRefObject<HTMLElement>;
    /**
     * The group's values when this item was grabbed with the keyboard, for
     * Escape to restore. Set only while grabbed. A plain field: a key sent
     * before Ember renders still sees the grab.
     */
    grabbedFrom?: V[];
    private ownX;
    private ownY;
    private zIndex?;
    get tag(): string;
    get point(): {
        x: MotionValue<number>;
        y: MotionValue<number>;
    };
    /** Raise the item above the others while it's away from its place. */
    private zIndexFor;
    /**
     * The props of the item's motion element. Reads every arg, and the
     * group's axis, so the modifier updates when they change.
     */
    motionProps(group: ReorderGroupContext<V>): MotionProps;
    /**
     * A keyboard grab is a drag without a pointer, so it shares whileDrag
     * (but not the drag callbacks, which need a pointer and PanInfo).
     */
    grab: Grab<V>;
    onDragStart: (event: PointerEvent, info: PanInfo) => void;
    onDrag: (event: PointerEvent, info: PanInfo) => void;
    onDragEnd: (event: PointerEvent, info: PanInfo) => void;
    onLayoutMeasure: (measured: Box) => void;
    onKeyDown: (event: KeyboardEvent) => void;
    /** The item focused last, or holding focus, is the group's tab stop. */
    onFocusIn: (event: FocusEvent) => void;
    /**
     * Focus leaving the item drops it. A blur from Glimmer moving the item's
     * element to its new place isn't focus leaving: the group focuses it
     * again once it has rendered.
     */
    onFocusOut: (event: FocusEvent) => void;
    willDestroy(): void;
}
export {};
//# sourceMappingURL=reorder-item.d.ts.map
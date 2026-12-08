/**
 * Ported from framer-motion src/components/Reorder/Group.tsx
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import Component from '@glimmer/component';
import { ContextBlock } from '../-private/context.ts';
import { ReorderGroupContext } from '../-private/reorder/group.ts';
import type { ReorderAxis } from '../-private/reorder/types.ts';
import type { MotionProps } from '../-private/types.ts';
/**
 * Generic over the values' array type, rather than their element type, so
 * a union of array types (`number[] | string[]`) is accepted as it is.
 */
export interface ReorderGroupSignature<L extends unknown[] = any[]> {
    Element: Element;
    Args: Omit<MotionProps, 'values'> & {
        /** The element to render. Defaults to `ul`. */
        as?: string;
        /**
         * The axis to reorder along. By default, this is detected from the item
         * layout. Use `"xy"` to explicitly enable wrapped layout reordering.
         */
        axis?: ReorderAxis;
        /**
         * Called with the new order of values, and the value that moved. This
         * fires for each step of a drag, not once when it ends.
         */
        onReorder: (newOrder: L, moved: L[number]) => void;
        /** The latest values, in order. */
        values: L;
    };
    Blocks: {
        default: [];
    };
}
/**
 * A list whose `<Reorder.Item>`s can be reordered by dragging them or with
 * the keyboard.
 *
 * ```gjs
 * <Reorder.Group @axis="y" @values={{this.items}} @onReorder={{this.setItems}}>
 *   {{#each this.items key="@identity" as |item|}}
 *     <Reorder.Item @value={{item}}>{{item}}</Reorder.Item>
 *   {{/each}}
 * </Reorder.Group>
 * ```
 */
export default class ReorderGroup<L extends unknown[] = any[]> extends Component<ReorderGroupSignature<L>> {
    context: ReorderGroupContext<L[number]>;
    block: ContextBlock<"reorder", ReorderGroupContext<L[number]>>;
    get tag(): string;
    /**
     * Everything else is passed to the group's own motion element. Browser
     * scroll anchoring is disabled on it: when items reorder, it can adjust
     * the scroll position, which interferes with drag position calculations.
     */
    get motionProps(): {
        style: {
            overflowAnchor: string;
        };
    };
    /**
     * Keeps the group's element, and runs after each render with new
     * `values`, as React's effects do.
     */
    didRender: import("ember-modifier").FunctionBasedModifier<{
        Args: {
            Positional: [L];
            Named: import("ember-modifier/-private/signature").EmptyObject;
        };
        Element: Element;
    }>;
    /**
     * A release that ends a reordering drag isn't a click. Browsers only
     * click an element holding both the press and release targets, so
     * whether it was clicked depended on which nodes moved. Swallow it here,
     * above every item, either way. The flag is cleared when the drag ends, a
     * frame after the release's click, or on the next press. Clicks with no
     * pointer press behind them (detail 0, e.g. keyboard) are left alone.
     */
    onPointerDownCapture: () => void;
    onClickCapture: (event: MouseEvent) => void;
    willDestroy(): void;
}
//# sourceMappingURL=reorder-group.d.ts.map
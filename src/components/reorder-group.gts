/**
 * Ported from framer-motion src/components/Reorder/Group.tsx
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { element } from 'ember-element-helper';
import { modifier } from 'ember-modifier';
import { invariant } from 'motion-utils';
import { ContextBlock } from '../-private/context.ts';
import { motionModifier } from '../-private/motion-modifier.ts';
import {
  ReorderGroupContext,
  type ReorderGroupArgs,
} from '../-private/reorder/group.ts';
import type { ReorderAxis } from '../-private/reorder/types.ts';
import type { MotionProps } from '../-private/types.ts';

/**
 * Generic over the values' array type, rather than their element type, so
 * a union of array types (`number[] | string[]`) is accepted as it is.
 */
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- an untyped group accepts any values and onReorder handler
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
  Blocks: { default: [] };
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
export default class ReorderGroup<
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- see ReorderGroupSignature
  L extends unknown[] = any[],
> extends Component<ReorderGroupSignature<L>> {
  context = new ReorderGroupContext<L[number]>(
    () => this.args as unknown as ReorderGroupArgs<L[number]>,
  );
  block = new ContextBlock<'reorder', ReorderGroupContext<L[number]>>(
    'reorder',
    this.context,
  );

  get tag(): string {
    return this.args.as ?? 'ul';
  }

  /**
   * Everything else is passed to the group's own motion element. Browser
   * scroll anchoring is disabled on it: when items reorder, it can adjust
   * the scroll position, which interferes with drag position calculations.
   */
  get motionProps() {
    const {
      as: _as,
      axis: _axis,
      values: _values,
      onReorder: _onReorder,
      style,
      ...props
    } = this.args;
    return {
      ...props,
      style: { overflowAnchor: 'none', ...(style as object | undefined) },
    };
  }

  /**
   * Keeps the group's element, and runs after each render with new
   * `values`, as React's effects do.
   */
  didRender = modifier((element: Element, [_values]: [L]) => {
    invariant(
      Boolean(this.args.values),
      'Reorder.Group must be provided a values prop',
    );
    this.context.groupRef.current = element;
    this.context.didRenderValues();
  });

  /**
   * A release that ends a reordering drag isn't a click. Browsers only
   * click an element holding both the press and release targets, so
   * whether it was clicked depended on which nodes moved. Swallow it here,
   * above every item, either way. The flag is cleared when the drag ends, a
   * frame after the release's click, or on the next press. Clicks with no
   * pointer press behind them (detail 0, e.g. keyboard) are left alone.
   */
  onPointerDownCapture = () => {
    this.context.hasReordered.current = false;
  };

  onClickCapture = (event: MouseEvent) => {
    if (this.context.hasReordered.current && event.detail) {
      this.context.hasReordered.current = false;
      event.stopPropagation();
      event.preventDefault();
    }
  };

  willDestroy() {
    super.willDestroy();
    this.context.isDestroyed = true;
    this.context.groupRef.current = null;
  }

  <template>
    {{#let (element this.tag) as |Tag|}}
      <Tag
        ...attributes
        {{motionModifier __props=this.motionProps}}
        {{! eslint-disable-next-line ember/template-no-pointer-down-event-binding -- a new press clears the reorder flag before its click }}
        {{on "pointerdown" this.onPointerDownCapture capture=true}}
        {{on "click" this.onClickCapture capture=true}}
        {{this.didRender @values}}
      >{{this.block.start}}{{yield}}{{this.block.end}}</Tag>
    {{/let}}
  </template>
}

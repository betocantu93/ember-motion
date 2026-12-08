/**
 * Ported from framer-motion src/components/Reorder/Item.tsx
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import Component from '@glimmer/component';
import { capabilities, setModifierManager } from '@ember/modifier';
import { element } from 'ember-element-helper';
import type { ModifierLike } from '@glint/template';
import {
  isMotionValue,
  motionValue,
  transformValue,
  visualElementStore,
  type MotionValue,
  type PanInfo,
  type VisualElement,
} from 'motion-dom';
import { invariant, type Box } from 'motion-utils';
import { findBlock } from '../-private/context.ts';
import { readProps } from '../-private/modifier.ts';
import { MotionState } from '../-private/state.ts';
import type { ReorderGroupContext } from '../-private/reorder/group.ts';
import {
  autoScrollIfNeeded,
  resetAutoScrollState,
} from '../-private/reorder/auto-scroll.ts';
import type { ElementRefObject, Grab } from '../-private/reorder/types.ts';
import type { MotionProps } from '../-private/types.ts';

type DragHandler = (event: PointerEvent, info: PanInfo) => void;

// eslint-disable-next-line @typescript-eslint/no-explicit-any -- like Motion for React, an item's value type defaults to any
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
  Blocks: { default: [] };
}

/** Args handled here, not passed to the item's motion element. */
const ownArgs = new Set([
  'as',
  'value',
  'layout',
  'style',
  'tabIndex',
  'onDragStart',
  'onDrag',
  'onDragEnd',
  'onKeyDown',
  'onFocus',
  'onBlur',
]);

/* -------------------------------------------------------------------- */
/* Modifier                                                             */
/* -------------------------------------------------------------------- */

interface Bucket {
  item: ReorderItem<unknown>;
  element: HTMLElement;
  group: ReorderGroupContext;
  state: MotionState;
  /** A `tabindex` attribute passed to the item, which wins. */
  hasOwnTabIndex: boolean;
}

/**
 * Sync the parts of an item that aren't motion props: its element in the
 * group, and its place in the tab order.
 */
function sync(bucket: Bucket) {
  const { item, element, group } = bucket;
  const value = item.args.value;
  group.elements.set(value, item.ref);

  if (bucket.hasOwnTabIndex) return;
  const tabIndex = item.args.tabIndex ?? (group.isTabStop(value) ? 0 : -1);
  if (element.getAttribute('tabindex') !== String(tabIndex)) {
    element.setAttribute('tabindex', String(tabIndex));
  }
}

/**
 * Items find their group through the DOM, so everything that needs it
 * happens here, once the element is in the document.
 */
class ReorderItemModifierManager {
  capabilities = capabilities('3.22');

  createModifier() {
    return {} as Bucket;
  }

  installModifier(
    bucket: Bucket,
    element: HTMLElement,
    args: { positional: [ReorderItem] },
  ) {
    const item = args.positional[0];
    const group = findBlock<ReorderGroupContext>(element, 'reorder')?.value;
    invariant(Boolean(group), 'Reorder.Item must be a child of Reorder.Group');

    bucket.item = item;
    bucket.element = element;
    bucket.group = group!;
    bucket.hasOwnTabIndex = element.hasAttribute('tabindex');
    item.group = group;
    item.ref.current = element;

    sync(bucket);
    bucket.state = new MotionState(element, item.motionProps(group!));
    bucket.state.liveArgs = item.args;

    element.addEventListener('keydown', item.onKeyDown);
    element.addEventListener('focusin', item.onFocusIn);
    element.addEventListener('focusout', item.onFocusOut);
    group!.scheduleCheckTabStop();
  }

  updateModifier(bucket: Bucket) {
    const { item, group } = bucket;
    sync(bucket);
    bucket.state.setProps(item.motionProps(group));
  }

  destroyModifier(bucket: Bucket) {
    const { item, element, group, state } = bucket;
    state.willDestroy();
    element.removeEventListener('keydown', item.onKeyDown);
    element.removeEventListener('focusin', item.onFocusIn);
    element.removeEventListener('focusout', item.onFocusOut);
    if (item.ref.current === element) item.ref.current = null;
    const value = item.args.value;
    if (group.elements.get(value) === item.ref) group.elements.delete(value);
    group.scheduleCheckTabStop();
  }
}

const reorderItemManager = new ReorderItemModifierManager();
const reorderItem = setModifierManager(
  () => reorderItemManager,
  {},
) as unknown as ModifierLike<{
  Element: Element;
  Args: { Positional: [ReorderItem] };
}>;

/**
 * An item of a `<Reorder.Group>`, that can be dragged, or grabbed with
 * Space and moved with the arrow keys, to reorder the group's values.
 */
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- see ReorderItemSignature
export default class ReorderItem<V = any> extends Component<
  ReorderItemSignature<V>
> {
  group?: ReorderGroupContext<V>;
  ref: ElementRefObject<HTMLElement> = { current: null };

  /**
   * The group's values when this item was grabbed with the keyboard, for
   * Escape to restore. Set only while grabbed. A plain field: a key sent
   * before Ember renders still sees the grab.
   */
  grabbedFrom?: V[];

  private ownX = motionValue(0);
  private ownY = motionValue(0);
  private zIndex?: { x: MotionValue; y: MotionValue; value: MotionValue };

  get tag(): string {
    return this.args.as ?? 'li';
  }

  get point(): { x: MotionValue<number>; y: MotionValue<number> } {
    const style = (this.args.style ?? {}) as Record<string, unknown>;
    return {
      x: isMotionValue(style.x) ? (style.x as MotionValue<number>) : this.ownX,
      y: isMotionValue(style.y) ? (style.y as MotionValue<number>) : this.ownY,
    };
  }

  /** Raise the item above the others while it's away from its place. */
  private zIndexFor(x: MotionValue<number>, y: MotionValue<number>) {
    if (this.zIndex?.x !== x || this.zIndex.y !== y) {
      this.zIndex?.value.destroy();
      this.zIndex = {
        x,
        y,
        value: transformValue(() => (x.get() || y.get() ? 1 : 'unset')),
      };
    }
    return this.zIndex.value;
  }

  /**
   * The props of the item's motion element. Reads every arg, and the
   * group's axis, so the modifier updates when they change.
   */
  motionProps(group: ReorderGroupContext<V>) {
    const args = this.args as Record<string, unknown>;
    const rest: Record<string, unknown> = {};
    for (const key of Object.keys(args)) {
      if (!ownArgs.has(key)) rest[key] = args[key];
    }
    const { point } = this;
    const { axis } = group;

    return readProps({
      drag: axis === 'xy' ? true : axis,
      ...rest,
      dragSnapToOrigin: true,
      style: {
        ...(this.args.style ?? {}),
        x: point.x,
        y: point.y,
        zIndex: this.zIndexFor(point.x, point.y),
      },
      layout: this.args.layout ?? true,
      onDragStart: this.onDragStart,
      onDrag: this.onDrag,
      onDragEnd: this.onDragEnd,
      onLayoutMeasure: this.onLayoutMeasure,
    });
  }

  /**
   * A keyboard grab is a drag without a pointer, so it shares whileDrag
   * (but not the drag callbacks, which need a pointer and PanInfo).
   */
  grab: Grab<V> = (element, from) => {
    this.grabbedFrom = from;
    const visualElement = visualElementStore.get(element) as
      VisualElement | undefined;
    void visualElement?.animationState?.setActive('whileDrag', !!from);
  };

  onDragStart = (event: PointerEvent, info: PanInfo) => {
    this.args.onDragStart?.(event, info);
  };

  onDrag = (event: PointerEvent, info: PanInfo) => {
    const group = this.group;
    if (group) {
      const { velocity, point: pointerPoint } = info;
      const { x, y } = this.point;
      group.updateOrder(this.args.value, { x: x.get(), y: y.get() }, velocity);

      const { axis } = group;
      const scrollAxis =
        axis === 'xy'
          ? Math.abs(velocity.x) > Math.abs(velocity.y)
            ? 'x'
            : 'y'
          : axis;
      autoScrollIfNeeded(
        group.groupRef.current,
        pointerPoint[scrollAxis],
        scrollAxis,
        velocity[scrollAxis],
      );
    }
    this.args.onDrag?.(event, info);
  };

  onDragEnd = (event: PointerEvent, info: PanInfo) => {
    // Runs a frame after release, so after the release's click
    if (this.group) this.group.hasReordered.current = false;
    resetAutoScrollState();
    this.args.onDragEnd?.(event, info);
  };

  onLayoutMeasure = (measured: Box) => {
    this.group?.registerItem(this.args.value, measured, this.ref);
  };

  onKeyDown = (event: KeyboardEvent) => {
    this.args.onKeyDown?.(event);
    this.group?.onKeyDown(event, this.args.value, this.grabbedFrom, this.grab);
  };

  /** The item focused last, or holding focus, is the group's tab stop. */
  onFocusIn = (event: FocusEvent) => {
    this.args.onFocus?.(event);
    this.group?.setActive(this.args.value);
  };

  /**
   * Focus leaving the item drops it. A blur from Glimmer moving the item's
   * element to its new place isn't focus leaving: the group focuses it
   * again once it has rendered.
   */
  onFocusOut = (event: FocusEvent) => {
    this.args.onBlur?.(event);
    if (this.group?.isMoving && !event.relatedTarget) return;
    if (this.grabbedFrom) this.grab(event.currentTarget as Element);
  };

  willDestroy() {
    super.willDestroy();
    this.zIndex?.value.destroy();
  }

  <template>
    {{#let (element this.tag) as |Tag|}}
      <Tag ...attributes {{reorderItem this}}>{{yield}}</Tag>
    {{/let}}
  </template>
}

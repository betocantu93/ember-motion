/**
 * The state `<Reorder.Group>` shares with its `<Reorder.Item>`s: the
 * equivalent of framer-motion's ReorderContext value.
 *
 * Ported from framer-motion src/components/Reorder/Group.tsx
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion, without
 * Reorder.Board.
 */
import { tracked } from '@glimmer/tracking';
import { schedule, scheduleOnce } from '@ember/runloop';
import { moveItem, type Box, type Point } from 'motion-utils';
import { checkReorder, keyTarget } from './check-reorder.ts';
import { detectAxis } from './detect-axis.ts';
import type { ElementRefObject, Grab, ItemData, ReorderAxis } from './types.ts';

export interface ReorderGroupArgs<V> {
  axis?: ReorderAxis;
  values: V[];
  onReorder: (newOrder: V[], moved: V) => void;
}

const keys = ['ArrowUp', 'ArrowLeft', 'ArrowDown', 'ArrowRight', 'Home', 'End'];

export class ReorderGroupContext<V = unknown> {
  /** The item focused last: the group's tab stop while it's in `values`. */
  @tracked private active?: V;
  @tracked private detectedAxis: ReorderAxis = 'y';

  readonly items = new Map<V, ItemData<V>>();
  /** Each mounted item's element, for arrow keys to focus. */
  readonly elements = new Map<V, ElementRefObject<HTMLElement>>();
  readonly groupRef: ElementRefObject = { current: null };
  readonly hasReordered = { current: false };
  private isReordering = false;
  /**
   * Set from a commit until it has rendered, while Glimmer may move the
   * focused item's element (which blurs it) to its new place.
   */
  isMoving = false;
  isDestroyed = false;

  private getArgs: () => ReorderGroupArgs<V>;

  constructor(getArgs: () => ReorderGroupArgs<V>) {
    this.getArgs = getArgs;
  }

  get values(): V[] {
    return this.getArgs().values ?? [];
  }

  get axis(): ReorderAxis {
    return this.getArgs().axis || this.detectedAxis;
  }

  private get tabStop(): V | undefined {
    const { values, active } = this;
    return active !== undefined && values.includes(active) ? active : values[0];
  }

  isRendered = (value?: V) =>
    Boolean(this.elements.get(value as V)?.current?.isConnected);

  /**
   * Whether an item is in the tab order. Only one in `values` is: the
   * last focused, or the first rendered.
   */
  isTabStop = (value: V) =>
    value === this.tabStop || !this.values.includes(value);

  /** Only values in `values` can be the tab stop. */
  setActive = (value: V | undefined) => {
    if (value === undefined || !this.values.includes(value)) return;
    if (this.active !== value) this.active = value;
  };

  /**
   * If the tab stop isn't rendered (e.g. it's virtualized), the first
   * rendered item takes its place. Items check again when they unmount.
   */
  checkTabStop = () => {
    if (this.isDestroyed) return;
    if (!this.isRendered(this.tabStop))
      this.setActive(this.values.find(this.isRendered));
  };

  /** Check the tab stop once this render is done (React's useEffect). */
  scheduleCheckTabStop() {
    // eslint-disable-next-line ember/no-runloop -- runs after this render, like React's useEffect
    scheduleOnce('afterRender', this, this.checkTabStop);
  }

  /**
   * After a render with new `values`: forget the data of values that have
   * gone, and allow the next reorder.
   */
  didRenderValues() {
    const values = new Set(this.values);
    this.items.forEach(
      (_, value) => values.has(value) || this.items.delete(value),
    );
    /**
     * Only clear the guard once the new order has been rendered.
     */
    this.isReordering = false;
    this.scheduleCheckTabStop();
  }

  getOrder = () => this.values.flatMap((value) => this.items.get(value) || []);

  private isRTL() {
    const group = this.groupRef.current;
    return (
      group?.ownerDocument.defaultView?.getComputedStyle(group).direction ===
      'rtl'
    );
  }

  /**
   * Write the new order of the measured items back into the slots they
   * hold in `values`, leaving unmeasured (e.g. virtualized) values in place.
   */
  private commit(newOrder: ItemData<V>[], moved: V) {
    const { values } = this;
    let i = 0;
    const newValues = values.map((value) =>
      this.items.has(value) ? newOrder[i++]!.value : value,
    );
    if (!newValues.some((value, j) => value !== values[j])) return;

    this.keepFocus();
    this.getArgs().onReorder(newValues, moved);
  }

  /**
   * React restores focus to an element it moves. Glimmer doesn't: moving the
   * focused item's element blurs it. So once the new order has rendered,
   * focus it again, and until then ignore its blur.
   */
  private keepFocus() {
    const focused = this.groupRef.current?.ownerDocument
      .activeElement as HTMLElement | null;
    if (!focused || !this.groupRef.current!.contains(focused)) return;
    this.isMoving = true;
    // eslint-disable-next-line ember/no-runloop -- refocus once the moved item has re-rendered
    schedule('afterRender', () => {
      this.isMoving = false;
      if (
        focused.isConnected &&
        focused.ownerDocument.activeElement !== focused
      ) {
        focused.focus({ preventScroll: true });
      }
    });
  }

  /**
   * Space grabs and drops the item, arrows along `axis` move the grabbed
   * item one place, or a row in a grid (see keyTarget), or move focus that
   * way if it isn't grabbed. Home and End go to either end. Escape restores
   * the order in `from`, the values when it was grabbed. Keys from children
   * or with modifiers (Alt+Left etc.) are left alone.
   */
  onKeyDown = (
    event: KeyboardEvent,
    item: V,
    from: V[] | undefined,
    grab: Grab<V>,
  ) => {
    const { key, currentTarget } = event;
    if (
      event.defaultPrevented ||
      event.target !== currentTarget ||
      event.altKey ||
      event.ctrlKey ||
      event.metaKey
    ) {
      return;
    }
    const element = currentTarget as Element;
    const { values, axis } = this;

    const order = this.getOrder();
    const keyIndex = keys.indexOf(key);
    const isX = keyIndex % 2;
    if (key === ' ') {
      if (!event.repeat) grab(element, from ? undefined : values);
    } else if (keyIndex < 0 && !(key === 'Escape' && from)) {
      return;
    } else if (key === 'Escape' && from) {
      grab(element);
      /**
       * Values added since the grab keep their slots.
       */
      const kept = from.flatMap((value) =>
        order.filter((data) => data.value === value),
      );
      this.commit(
        order.map((data) => (from.includes(data.value) ? kept.shift()! : data)),
        item,
      );
    } else {
      const isAlongAxis =
        keyIndex > 3 || axis === 'xy' || axis === (isX ? 'x' : 'y');
      /**
       * Focus only moves between rendered items.
       */
      const list = from
        ? order
        : order.filter(({ value }) => this.isRendered(value));
      const index = list.findIndex(({ value }) => value === item);
      const target = isAlongAxis
        ? keyTarget(list, index, keyIndex, axis, !!isX && this.isRTL())
        : -1;
      if (target > -1) {
        if (from) {
          this.commit(moveItem(order, index, target), item);
        } else {
          this.elements.get(list[target]!.value)?.current?.focus();
        }
      } else if (!isAlongAxis) {
        return;
      }
    }
    event.preventDefault();
  };

  registerItem = (value: V, layout: Box, ref?: ElementRefObject) => {
    this.items.set(value, { value, layout, ref });

    if (!this.getArgs().axis) {
      const nextAxis = detectAxis(this.getOrder().map((data) => data.layout));
      if (nextAxis !== this.detectedAxis) this.detectedAxis = nextAxis;
    }
  };

  updateOrder = (item: V, offset: Point, velocity: Point) => {
    if (this.isReordering) return;

    const order = this.getOrder();
    const newOrder = checkReorder(
      order,
      item,
      offset,
      velocity,
      this.axis,
      this.isRTL() ? 'rtl' : 'ltr',
    );

    if (order !== newOrder) {
      this.isReordering = true;
      this.hasReordered.current = true;
      this.commit(newOrder, item);
    }
  };
}

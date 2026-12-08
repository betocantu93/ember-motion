import Component from '@glimmer/component';
import { setModifierManager, capabilities } from '@ember/modifier';
import { element } from 'ember-element-helper';
import { motionValue, isMotionValue, transformValue, visualElementStore } from 'motion-dom';
import { invariant } from 'motion-utils';
import { findBlock } from '../-private/context.js';
import { readProps } from '../-private/modifier.js';
import { MotionState } from '../-private/state.js';
import { autoScrollIfNeeded, resetAutoScrollState } from '../-private/reorder/auto-scroll.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/** Args handled here, not passed to the item's motion element. */const ownArgs = new Set(['as', 'value', 'layout', 'style', 'tabIndex', 'onDragStart', 'onDrag', 'onDragEnd', 'onKeyDown', 'onFocus', 'onBlur']);
/* -------------------------------------------------------------------- */ /* Modifier                                                             */ /* -------------------------------------------------------------------- */

/**
 * Sync the parts of an item that aren't motion props: its element in the
 * group, and its place in the tab order.
 */
function sync(bucket) {
  const {
    item,
    element,
    group
  } = bucket;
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
    return {};
  }
  installModifier(bucket, element, args) {
    const item = args.positional[0];
    const group = findBlock(element, 'reorder')?.value;
    invariant(Boolean(group), 'Reorder.Item must be a child of Reorder.Group');
    bucket.item = item;
    bucket.element = element;
    bucket.group = group;
    bucket.hasOwnTabIndex = element.hasAttribute('tabindex');
    item.group = group;
    item.ref.current = element;
    sync(bucket);
    bucket.state = new MotionState(element, item.motionProps(group));
    bucket.state.liveArgs = item.args;
    element.addEventListener('keydown', item.onKeyDown);
    element.addEventListener('focusin', item.onFocusIn);
    element.addEventListener('focusout', item.onFocusOut);
    group.scheduleCheckTabStop();
  }
  updateModifier(bucket) {
    const {
      item,
      group
    } = bucket;
    sync(bucket);
    bucket.state.setProps(item.motionProps(group));
  }
  destroyModifier(bucket) {
    const {
      item,
      element,
      group,
      state
    } = bucket;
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
const reorderItem = setModifierManager(() => reorderItemManager, {});
/**
 * An item of a `<Reorder.Group>`, that can be dragged, or grabbed with
 * Space and moved with the arrow keys, to reorder the group's values.
 */ // eslint-disable-next-line @typescript-eslint/no-explicit-any -- see ReorderItemSignature
class ReorderItem extends Component {
  group;
  ref = {
    current: null
  };
  /**
  * The group's values when this item was grabbed with the keyboard, for
  * Escape to restore. Set only while grabbed. A plain field: a key sent
  * before Ember renders still sees the grab.
  */
  grabbedFrom;
  ownX = motionValue(0);
  ownY = motionValue(0);
  zIndex;
  get tag() {
    return this.args.as ?? 'li';
  }
  get point() {
    const style = this.args.style ?? {};
    return {
      x: isMotionValue(style.x) ? style.x : this.ownX,
      y: isMotionValue(style.y) ? style.y : this.ownY
    };
  }
  /** Raise the item above the others while it's away from its place. */
  zIndexFor(x, y) {
    if (this.zIndex?.x !== x || this.zIndex.y !== y) {
      this.zIndex?.value.destroy();
      this.zIndex = {
        x,
        y,
        value: transformValue(() => x.get() || y.get() ? 1 : 'unset')
      };
    }
    return this.zIndex.value;
  }
  /**
  * The props of the item's motion element. Reads every arg, and the
  * group's axis, so the modifier updates when they change.
  */
  motionProps(group) {
    const args = this.args;
    const rest = {};
    for (const key of Object.keys(args)) {
      if (!ownArgs.has(key)) rest[key] = args[key];
    }
    const {
      point
    } = this;
    const {
      axis
    } = group;
    return readProps({
      drag: axis === 'xy' ? true : axis,
      ...rest,
      dragSnapToOrigin: true,
      style: {
        ...(this.args.style ?? {}),
        x: point.x,
        y: point.y,
        zIndex: this.zIndexFor(point.x, point.y)
      },
      layout: this.args.layout ?? true,
      onDragStart: this.onDragStart,
      onDrag: this.onDrag,
      onDragEnd: this.onDragEnd,
      onLayoutMeasure: this.onLayoutMeasure
    });
  }
  /**
  * A keyboard grab is a drag without a pointer, so it shares whileDrag
  * (but not the drag callbacks, which need a pointer and PanInfo).
  */
  grab = (element, from) => {
    this.grabbedFrom = from;
    const visualElement = visualElementStore.get(element);
    void visualElement?.animationState?.setActive('whileDrag', !!from);
  };
  onDragStart = (event, info) => {
    this.args.onDragStart?.(event, info);
  };
  onDrag = (event, info) => {
    const group = this.group;
    if (group) {
      const {
        velocity,
        point: pointerPoint
      } = info;
      const {
        x,
        y
      } = this.point;
      group.updateOrder(this.args.value, {
        x: x.get(),
        y: y.get()
      }, velocity);
      const {
        axis
      } = group;
      const scrollAxis = axis === 'xy' ? Math.abs(velocity.x) > Math.abs(velocity.y) ? 'x' : 'y' : axis;
      autoScrollIfNeeded(group.groupRef.current, pointerPoint[scrollAxis], scrollAxis, velocity[scrollAxis]);
    }
    this.args.onDrag?.(event, info);
  };
  onDragEnd = (event, info) => {
    // Runs a frame after release, so after the release's click
    if (this.group) this.group.hasReordered.current = false;
    resetAutoScrollState();
    this.args.onDragEnd?.(event, info);
  };
  onLayoutMeasure = measured => {
    this.group?.registerItem(this.args.value, measured, this.ref);
  };
  onKeyDown = event => {
    this.args.onKeyDown?.(event);
    this.group?.onKeyDown(event, this.args.value, this.grabbedFrom, this.grab);
  };
  /** The item focused last, or holding focus, is the group's tab stop. */
  onFocusIn = event => {
    this.args.onFocus?.(event);
    this.group?.setActive(this.args.value);
  };
  /**
  * Focus leaving the item drops it. A blur from Glimmer moving the item's
  * element to its new place isn't focus leaving: the group focuses it
  * again once it has rendered.
  */
  onFocusOut = event => {
    this.args.onBlur?.(event);
    if (this.group?.isMoving && !event.relatedTarget) return;
    if (this.grabbedFrom) this.grab(event.currentTarget);
  };
  willDestroy() {
    super.willDestroy();
    this.zIndex?.value.destroy();
  }
  static {
    setComponentTemplate(precompileTemplate("{{#let (element this.tag) as |Tag|}}\n  <Tag ...attributes {{reorderItem this}}>{{yield}}</Tag>\n{{/let}}", {
      strictMode: true,
      scope: () => ({
        element,
        reorderItem
      })
    }), this);
  }
}

export { ReorderItem as default };
//# sourceMappingURL=reorder-item.js.map

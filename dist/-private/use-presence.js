import { tracked } from '@glimmer/tracking';
import { setModifierManager, capabilities } from '@ember/modifier';
import { findBlock } from './context.js';
import { g, i } from 'decorator-transforms/runtime-esm';

/**
 * Ember's `usePresence`, `useIsPresent` and `usePresenceData`.
 *
 * React's hooks read the presence context of the component they're called
 * in. Glimmer has no context, so here the hook returns a handle that is also
 * a modifier: put it on an element inside `<AnimatePresence>` and it finds
 * the presence child that element belongs to.
 *
 * ```gjs
 * class Card extends Component {
 *   presence = usePresence({
 *     onExit: async (element) => {
 *       await animate(element, { opacity: 0 }).finished;
 *     },
 *   });
 *   <template><div {{this.presence}}>…</div></template>
 * }
 * ```
 *
 * When the element's presence child is removed, `<AnimatePresence>` keeps
 * it on screen until every subscribed handle calls `safeToRemove()` (or the
 * promise returned by `onExit` settles), alongside the exit animations of
 * any motion elements in it. Glimmer no longer renders the removed content,
 * so `isPresent` and `safeToRemove` are for JavaScript (an `onExit`
 * callback, or code that captured the handle) rather than templates.
 */
let handleId = 0;
class PresenceHandle {
  static {
    g(this.prototype, "isPresent", [tracked], function () {
      return true;
    });
  }
  #isPresent = (i(this, "isPresent"), void 0);
  /** `false` once the element has started to exit. */
  static {
    g(this.prototype, "safeToRemove", [tracked], function () {
      return null;
    });
  }
  #safeToRemove = (i(this, "safeToRemove"), void 0);
  /**
   * While exiting, call this to let `<AnimatePresence>` remove the element.
   * `null` while present (or when not subscribed), as in React.
   */
  id = `use-presence-${handleId++}`;
  options;
  element = null;
  presence;
  presenceChild;
  unregister;
  isDone = false;
  constructor(options = {}) {
    this.options = options;
  }
  get subscribe() {
    return this.options.subscribe !== false;
  }

  /**
   * The `custom` value of the enclosing `<AnimatePresence>`, like React's
   * `usePresenceData`. `undefined` outside one.
   */
  get custom() {
    return this.presence?.options.custom;
  }

  /** @internal */
  attach(element) {
    this.element = element;
    const presence = findBlock(element, 'presence')?.value;
    const child = presence?.childFor(element);
    if (!presence || !child) return;
    this.presence = presence;
    this.presenceChild = child;
    child.listeners.add(this);
    if (this.subscribe) this.unregister = child.context.register(this.id);
  }

  /** @internal Called by the presence child as it starts to exit. */
  exit(context) {
    const remove = () => {
      if (this.isDone || !this.subscribe) return;
      this.isDone = true;
      context.onExitComplete?.(this.id);
    };
    this.isPresent = false;
    this.safeToRemove = this.subscribe ? remove : null;
    const result = this.element ? this.options.onExit?.(this.element, remove) : undefined;
    if (result && typeof result.then === 'function') result.then(remove, remove);
  }

  /** @internal The modifier was torn down. */
  detach() {
    if (this.presence?.handleRemoval(this)) return;
    // Removed without waiting (nothing to wait for, or not subscribed).
    if (this.presenceChild) this.isPresent = false;
    this.destroy();
  }

  /** @internal */
  destroy() {
    this.presenceChild?.listeners.delete(this);
    this.unregister?.();
    this.unregister = undefined;
  }
}
setModifierManager(() => ({
  capabilities: capabilities('3.22'),
  createModifier(handle) {
    return {
      handle
    };
  },
  installModifier(bucket, element) {
    bucket.handle.attach(element);
  },
  updateModifier() {},
  destroyModifier(bucket) {
    bucket.handle.detach();
  }
}), PresenceHandle.prototype);

/**
 * A `PresenceHandle`, typed so Glint accepts it in modifier position.
 */

/**
 * Port of React's `usePresence`: lets a component outside of `motion`
 * delay its removal from `<AnimatePresence>` until it's ready.
 */
function usePresence(options = {}) {
  return new PresenceHandle(options);
}

/**
 * Port of React's `useIsPresent`: tracks whether the element is present
 * without holding up its removal.
 */
function useIsPresent() {
  return usePresence({
    subscribe: false
  });
}

/**
 * Port of React's `usePresenceData`: a handle whose `custom` is the
 * enclosing `<AnimatePresence @custom>`.
 */
const usePresenceData = useIsPresent;

export { PresenceHandle, useIsPresent, usePresence, usePresenceData };
//# sourceMappingURL=use-presence.js.map

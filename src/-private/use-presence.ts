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
import { tracked } from '@glimmer/tracking';
import { capabilities, setModifierManager } from '@ember/modifier';
import type { PresenceContextProps } from 'motion-dom';
import { findBlock } from './context.ts';
import type {
  Presence,
  PresenceChild,
  PresenceListener,
  PresenceMember,
} from './presence.ts';

export type SafeToRemove = () => void;

export interface UsePresenceOptions {
  /**
   * Hold the element on screen while it exits, until `safeToRemove` is
   * called. Defaults to `true`; `useIsPresent` sets it to `false`.
   */
  subscribe?: boolean;
  /**
   * Called when the element starts to exit. If it returns a promise, the
   * element is removed once it settles; otherwise call `safeToRemove`.
   */
  onExit?: (
    element: Element,
    safeToRemove: SafeToRemove,
  ) => void | Promise<unknown>;
}

let handleId = 0;

export class PresenceHandle implements PresenceListener, PresenceMember {
  /** `false` once the element has started to exit. */
  @tracked isPresent = true;
  /**
   * While exiting, call this to let `<AnimatePresence>` remove the element.
   * `null` while present (or when not subscribed), as in React.
   */
  @tracked safeToRemove: SafeToRemove | null = null;

  readonly id = `use-presence-${handleId++}`;
  readonly options: UsePresenceOptions;
  element: Element | null = null;
  presence?: Presence;
  presenceChild?: PresenceChild;
  private unregister?: () => void;
  private isDone = false;

  constructor(options: UsePresenceOptions = {}) {
    this.options = options;
  }

  get subscribe() {
    return this.options.subscribe !== false;
  }

  /**
   * The `custom` value of the enclosing `<AnimatePresence>`, like React's
   * `usePresenceData`. `undefined` outside one.
   */
  get custom(): unknown {
    return this.presence?.options.custom;
  }

  /** @internal */
  attach(element: Element) {
    this.element = element;
    const presence = findBlock<Presence>(element, 'presence')?.value;
    const child = presence?.childFor(element);
    if (!presence || !child) return;
    this.presence = presence;
    this.presenceChild = child;
    child.listeners.add(this);
    if (this.subscribe) this.unregister = child.context.register(this.id);
  }

  /** @internal Called by the presence child as it starts to exit. */
  exit(context: PresenceContextProps) {
    const remove = () => {
      if (this.isDone || !this.subscribe) return;
      this.isDone = true;
      context.onExitComplete?.(this.id);
    };
    this.isPresent = false;
    this.safeToRemove = this.subscribe ? remove : null;

    const result = this.element
      ? this.options.onExit?.(this.element, remove)
      : undefined;
    if (result && typeof result.then === 'function')
      result.then(remove, remove);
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

interface Bucket {
  handle: PresenceHandle;
}

setModifierManager(
  () => ({
    capabilities: capabilities('3.22'),
    createModifier(handle: PresenceHandle): Bucket {
      return { handle };
    },
    installModifier(bucket: Bucket, element: Element) {
      bucket.handle.attach(element);
    },
    updateModifier() {},
    destroyModifier(bucket: Bucket) {
      bucket.handle.detach();
    },
  }),
  PresenceHandle.prototype,
);

/**
 * A `PresenceHandle`, typed so Glint accepts it in modifier position.
 */
export type PresenceModifier = PresenceHandle & ((element: Element) => void);

/**
 * Port of React's `usePresence`: lets a component outside of `motion`
 * delay its removal from `<AnimatePresence>` until it's ready.
 */
export function usePresence(
  options: UsePresenceOptions = {},
): PresenceModifier {
  return new PresenceHandle(options) as PresenceModifier;
}

/**
 * Port of React's `useIsPresent`: tracks whether the element is present
 * without holding up its removal.
 */
export function useIsPresent(): PresenceModifier {
  return usePresence({ subscribe: false });
}

/**
 * Port of React's `usePresenceData`: a handle whose `custom` is the
 * enclosing `<AnimatePresence @custom>`.
 */
export const usePresenceData = useIsPresent;

/**
 * Exit animations for Ember.
 *
 * Glimmer removes an element from the DOM *before* running its modifiers'
 * destructors, so by the time ember-motion hears that an element is going,
 * it's already gone. `<AnimatePresence>` watches its container with a
 * MutationObserver, which records where each removed child was. When a
 * child that has exit animations is removed, the same node is put back where
 * it was, its exit animations run, and then it's removed for good. Glimmer
 * no longer tracks the node, so this doesn't disturb its bookkeeping.
 *
 * Like React, only direct children of `<AnimatePresence>` (here: the
 * top-level nodes rendered in its block) animate out; every motion element
 * inside a removed child runs its `exit`.
 */
import { frame, type PresenceContextProps } from 'motion-dom';
import { schedule } from '@ember/runloop';
import { ContextBlock, findBlock } from './context.ts';
import { addBeforeRender, afterFlush } from './scheduler.ts';
import { layoutTracker } from './layout.ts';
import { mountStates, type MotionState } from './state.ts';

export type PresenceMode = 'sync' | 'wait' | 'popLayout';

/** A popLayout child's layout, measured before Glimmer re-renders. */
interface PopBox {
  width: number;
  height: number;
  offsetTop: number;
  offsetLeft: number;
  /** Viewport position, to correct for the offsetParent moving. */
  left: number;
  top: number;
}

export interface PresenceOptions {
  initial?: boolean;
  custom?: unknown;
  mode?: PresenceMode;
  onExitComplete?: () => void;
  anchorX?: 'left' | 'right';
  anchorY?: 'top' | 'bottom';
  /**
   * Run the exits of this presence's children when a parent
   * `<AnimatePresence>` removes it, and hold up the parent's exit until
   * they're done.
   */
  propagate?: boolean;
}

/**
 * Something inside a presence child whose teardown can wait for the child's
 * exit: a motion element, a `usePresence` handle or a nested, propagating
 * `<AnimatePresence>`.
 */
export interface PresenceMember {
  presenceChild?: PresenceChild;
  isWaiting?: boolean;
  destroy(): void;
}

/**
 * A `usePresence` handle, told when its presence child starts to exit.
 */
export interface PresenceListener {
  exit(context: PresenceContextProps): void;
}

interface Removal {
  prev: Node | null;
  next: Node | null;
}

let childId = 0;

export class PresenceChild {
  readonly id = `presence-${childId++}`;
  readonly root: Node;
  readonly presence: Presence;
  /** Every motion element inside this child. */
  readonly states = new Set<MotionState>();
  /** Members whose teardown waits for the exit to finish. */
  readonly deferred = new Set<PresenceMember>();
  /** `usePresence` handles inside this child. */
  readonly listeners = new Set<PresenceListener>();
  /** Nested `<AnimatePresence propagate>`s inside this child. */
  readonly nested = new Set<Presence>();
  /** Exit animations to wait for, by id: true once complete. */
  readonly exits = new Map<string | number, boolean>();
  context: PresenceContextProps;
  isExiting = false;
  isComplete = false;

  constructor(presence: Presence, root: Node, initial: false | undefined) {
    this.presence = presence;
    this.root = root;
    this.context = this.makeContext(true, initial);
  }

  makeContext(
    isPresent: boolean,
    initial: false | undefined,
  ): PresenceContextProps {
    return {
      id: this.id,
      isPresent,
      initial,
      custom: isPresent ? undefined : this.presence.options.custom,
      register: (id: string | number) => {
        this.exits.set(id, false);
        return () => {
          this.exits.delete(id);
          this.checkComplete();
        };
      },
      onExitComplete: (id: string | number) => {
        if (this.exits.has(id)) this.exits.set(id, true);
        this.checkComplete();
      },
    };
  }

  /**
   * Whether anything inside needs to stay on screen as this child leaves.
   */
  get hasExitWork() {
    if (this.exits.size) return true;
    for (const state of this.states) {
      if (state.props.layoutId !== undefined && state.projection) return true;
    }
    return false;
  }

  checkComplete() {
    if (!this.isExiting || this.isComplete) return;
    for (const done of this.exits.values()) if (!done) return;

    for (const state of this.states) {
      if (
        state.props.layoutId !== undefined &&
        isLayoutHandoffPending(state.projection)
      )
        return;
    }

    this.isComplete = true;
    this.presence.completeExit(this);
  }
}

export class Presence {
  readonly block: ContextBlock<'presence', Presence>;
  private getOptions: () => PresenceOptions;
  isInitialRender = true;
  private children = new Map<Node, PresenceChild>();
  private exiting = new Set<PresenceChild>();
  private waiting: MotionState[] = [];
  private removals = new WeakMap<Node, Removal>();
  private observer?: MutationObserver;
  private observed?: Node;
  private boxes = new WeakMap<Node, PopBox>();
  private removeBeforeRender?: () => void;
  isDestroyed = false;

  constructor(getOptions: () => PresenceOptions) {
    this.block = new ContextBlock('presence', this);
    this.getOptions = getOptions;
    // Children rendered with this presence's first render keep initial={false}.
    // eslint-disable-next-line ember/no-runloop -- waits for the render after the first one
    schedule('afterRender', () =>
      // eslint-disable-next-line ember/no-runloop -- see above
      schedule('afterRender', () => {
        this.isInitialRender = false;
      }),
    );
  }

  /** Options as last read, for exits that outlive the component. */
  private lastOptions: PresenceOptions = {};
  /** Set once the `<AnimatePresence>` component is torn down. */
  isComponentDestroyed = false;

  get options(): PresenceOptions {
    if (!this.isComponentDestroyed) this.lastOptions = this.getOptions();
    return this.lastOptions;
  }

  /**
   * The presence child (top-level node in this block) that holds `element`.
   */
  childFor(element: Node): PresenceChild | undefined {
    const root = this.block.childContaining(element);
    if (!root) return undefined;
    this.observe();
    this.connectParent();
    if (this.options.mode === 'popLayout' && !this.removeBeforeRender) {
      this.removeBeforeRender = addBeforeRender(() => this.measureChildren());
    }

    let child = this.children.get(root);
    if (!child || child.isExiting) {
      const initial =
        this.isInitialRender && this.options.initial === false
          ? false
          : undefined;
      child = new PresenceChild(this, root, initial);
      this.children.set(root, child);
    }
    return child;
  }

  /**
   * With `propagate`, join the presence child of the parent
   * `<AnimatePresence>` this one sits in, so its exit waits for ours.
   */
  parent?: Presence;
  parentChild?: PresenceChild;
  private unregisterFromParent?: () => void;
  readonly id = `presence-group-${childId++}`;

  private connectParent() {
    if (!this.options.propagate || this.parentChild || !this.block.start)
      return;
    const parent = findBlock<Presence>(this.block.start, 'presence')?.value;
    const parentChild = parent?.childFor(this.block.start);
    if (!parent || !parentChild) return;
    this.parent = parent;
    this.parentChild = parentChild;
    parentChild.nested.add(this);
    this.unregisterFromParent = parentChild.context.register(this.id);
  }

  /** As a member of the parent presence child. */
  get presenceChild() {
    return this.parentChild;
  }

  /**
   * The parent presence child started to exit: every child of ours exits
   * too. They're still in the DOM, inside the parent's exiting node.
   */
  propagateExit() {
    for (const [root, child] of [...this.children]) {
      if (!root.isConnected || !child.hasExitWork) continue;
      this.beginExit(child, null);
    }
    // Nothing to wait for: let the parent finish (after it has started).
    if (!this.exiting.size) frame.postRender(() => this.checkPropagatedExit());
  }

  private checkPropagatedExit() {
    if (this.exiting.size || !this.parentChild?.isExiting) return;
    this.parentChild?.context.onExitComplete?.(this.id);
  }

  private observe() {
    const container = this.block.container;
    if (!container || this.observed === container) return;
    this.observer?.disconnect();
    this.observed = container;
    this.observer = new MutationObserver((records) => this.record(records));
    this.observer.observe(container, { childList: true });
  }

  private record(records: MutationRecord[]) {
    /**
     * Remember the neighbours each removed child had before this render,
     * so it holds its place among the children it sat between (#3746).
     * Nodes inserted earlier in the same render are skipped: Glimmer can
     * insert entering children before removing the exiting ones.
     */
    const added = new Set<Node>();
    for (const record of records) {
      let prev = record.previousSibling;
      while (prev && added.has(prev)) prev = prev.previousSibling;
      let next = record.nextSibling;
      while (next && added.has(next)) next = next.nextSibling;
      record.removedNodes.forEach((node) => {
        this.removals.set(node, { prev, next });
      });
      record.addedNodes.forEach((node) => added.add(node));
    }
  }

  private measureChildren() {
    if (this.options.mode !== 'popLayout') return;
    for (const [root] of this.children) {
      if (root instanceof HTMLElement && root.isConnected) {
        // Layout size, as framer-motion's PopChild reads it: unaffected by
        // transforms on the element or its ancestors.
        const computed = getComputedStyle(root);
        const { left, top } = root.getBoundingClientRect();
        this.boxes.set(root, {
          width: parseFloat(computed.width) || root.offsetWidth,
          height: parseFloat(computed.height) || root.offsetHeight,
          offsetTop: root.offsetTop,
          offsetLeft: root.offsetLeft,
          left,
          top,
        });
      }
    }
  }

  /**
   * In `mode="wait"`, entering children wait until every exit is done.
   */
  shouldWait(state: MotionState) {
    if (this.options.mode !== 'wait' || !this.exiting.size) return false;
    const root = state.presenceChild?.root;
    if (root instanceof HTMLElement || root instanceof SVGElement) {
      if (!root.hasAttribute('data-motion-waiting')) {
        root.setAttribute('data-motion-waiting', root.style.display);
        root.style.display = 'none';
      }
    }
    this.waiting.push(state);
    return true;
  }

  /**
   * A motion element inside this presence was torn down. Returns `true` if
   * its teardown is deferred until its exit animation completes.
   */
  handleRemoval(state: PresenceMember): boolean {
    const child = state.presenceChild;
    if (!child) return false;

    /**
     * A propagating presence removed along with its parent's child: let
     * the parent start its exit, which starts ours.
     */
    if (
      this.options.propagate &&
      !this.block.isConnected &&
      !child.isExiting &&
      this.parent?.handleRemoval(this)
    ) {
      if (!child.isExiting) return false;
    }

    if (this.isDestroyed && !child.isExiting) return false;

    if (child.isExiting) {
      if (child.isComplete) return false;
      child.deferred.add(state);
      return true;
    }

    if (state.isWaiting) {
      this.waiting = this.waiting.filter((s) => s !== state);
      return false;
    }

    if (!this.block.isConnected || child.root.isConnected) return false;

    const pending = this.observer?.takeRecords();
    if (pending) this.record(pending);

    const removal = this.removals.get(child.root);
    if (!removal || !child.hasExitWork) return false;

    this.beginExit(child, removal);
    child.deferred.add(state);
    return true;
  }

  private beginExit(child: PresenceChild, removal: Removal | null) {
    const { root } = child;

    // Put the node back where it was.
    if (removal) {
      const container = this.block.container!;
      const { prev, next } = removal;
      if (prev && prev.parentNode === container) {
        container.insertBefore(root, prev.nextSibling);
      } else if (next && next.parentNode === container) {
        container.insertBefore(root, next);
      } else {
        container.insertBefore(root, this.block.end ?? null);
      }
    }

    child.isExiting = true;
    this.exiting.add(child);
    this.children.delete(root);

    if (root instanceof HTMLElement || root instanceof SVGElement) {
      root.setAttribute('data-motion-exiting', '');
      root.style.pointerEvents = 'none';
      // An exiting element can't be focused, clicked or read by assistive
      // tech, as in framer-motion's PopChild.
      root.setAttribute('inert', '');
      if (root instanceof HTMLElement && this.options.mode === 'popLayout') {
        this.pop(root);
      }
    }

    const context = child.makeContext(false, undefined);
    child.context = context;

    /**
     * Give every element the new context before any starts its exit: a
     * parent's exit animates its variant children, which read `custom`
     * from their own presence context (React updates the context during
     * render, before the effects that start animations).
     */
    for (const state of child.states) {
      state.presenceContext = context;
      if (state.visualElement) state.visualElement.presenceContext = context;
    }

    for (const state of child.states) {
      const projection = state.projection;
      if (projection && state.props.layoutId !== undefined) {
        projection.isPresent = false;
        layoutTracker.willUpdate(state);
        if (!projection.relegate()) {
          frame.postRender(() => {
            if (!projection.getStack()?.members.length) child.checkComplete();
          });
        }
      }
      state.setPresenceContext(context);
    }
    for (const listener of child.listeners) listener.exit(context);
    for (const nested of child.nested) nested.propagateExit();

    // Wait a frame so layout animations can start before checking.
    frame.postRender(() => child.checkComplete());
  }

  private pop(root: HTMLElement) {
    const box = this.boxes.get(root);
    if (!box) return;
    const { anchorX = 'left', anchorY = 'top' } = this.options;
    const style = root.style;
    style.position = 'absolute';
    style.width = `${box.width}px`;
    style.height = `${box.height}px`;
    const parent = root.offsetParent as HTMLElement | null;
    if (anchorX === 'right' && parent) {
      style.right = `${parent.offsetWidth - box.offsetLeft - box.width}px`;
    } else {
      style.left = `${box.offsetLeft}px`;
    }
    if (anchorY === 'bottom' && parent) {
      style.bottom = `${parent.offsetHeight - box.offsetTop - box.height}px`;
    } else {
      style.top = `${box.offsetTop}px`;
    }

    /**
     * Popping the element out of the layout can move the offsetParent it's
     * pinned to, e.g. a bottom-anchored or centred container shrinking
     * around its remaining children (framer-motion #2348). Measure how far
     * it moved and offset it back.
     */
    const after = root.getBoundingClientRect();
    // Screen pixels to the offsetParent's CSS pixels, should it be scaled.
    const scaleX = parent
      ? parent.getBoundingClientRect().width / parent.offsetWidth || 1
      : 1;
    const scaleY = parent
      ? parent.getBoundingClientRect().height / parent.offsetHeight || 1
      : 1;
    const dx = (box.left - after.left) / scaleX;
    const dy = (box.top - after.top) / scaleY;
    if (Math.abs(dx) > 0.5) {
      if (anchorX === 'right' && parent) {
        style.right = `${parseFloat(style.right) - dx}px`;
      } else {
        style.left = `${parseFloat(style.left) + dx}px`;
      }
    }
    if (Math.abs(dy) > 0.5) {
      if (anchorY === 'bottom' && parent) {
        style.bottom = `${parseFloat(style.bottom) - dy}px`;
      } else {
        style.top = `${parseFloat(style.top) + dy}px`;
      }
    }
  }

  completeExit(child: PresenceChild) {
    const { root } = child;
    root.parentNode?.removeChild(root);

    for (const state of child.states) state.destroy();
    for (const state of child.deferred) state.destroy();
    child.states.clear();
    child.deferred.clear();

    this.exiting.delete(child);

    if (!this.exiting.size) {
      this.options.onExitComplete?.();
      this.releaseWaiting();
      if (this.parentChild?.isExiting) this.checkPropagatedExit();
      if (this.pendingDestroy) this.destroy();
    }
  }

  private pendingDestroy = false;

  private releaseWaiting() {
    if (!this.waiting.length) return;
    const waiting = this.waiting.splice(0).filter((s) => !s.isDestroyed);
    for (const state of waiting) {
      state.isWaiting = false;
      const root = state.presenceChild?.root;
      if (
        (root instanceof HTMLElement || root instanceof SVGElement) &&
        root.hasAttribute('data-motion-waiting')
      ) {
        root.style.display = root.getAttribute('data-motion-waiting') ?? '';
        root.removeAttribute('data-motion-waiting');
      }
    }
    mountStates(waiting);
  }

  destroy() {
    if (this.isDestroyed) return;
    /**
     * A propagating presence that's exiting with its parent's child keeps
     * going until its own children have animated out. Destructors can run
     * before the parent's exit starts, so check again after the render.
     */
    if (this.parentChild && !this.parent?.isDestroyed && !this.isDestroyed) {
      if (
        this.parentChild.isExiting &&
        !this.parentChild.isComplete &&
        this.exiting.size
      ) {
        this.pendingDestroy = true;
        return;
      }
      if (!this.pendingDestroy && !this.parentChild.isExiting) {
        this.pendingDestroy = true;
        afterFlush(() => {
          if (this.isDestroyed) return;
          if (
            this.parentChild?.isExiting &&
            !this.parentChild.isComplete &&
            this.exiting.size
          )
            return;
          this.destroy();
        });
        return;
      }
    }
    this.pendingDestroy = false;
    this.unregisterFromParent?.();
    this.unregisterFromParent = undefined;
    this.parentChild?.nested.delete(this);
    this.isDestroyed = true;
    this.observer?.disconnect();
    this.removeBeforeRender?.();
    for (const child of this.exiting) {
      child.root.parentNode?.removeChild(child.root);
      for (const state of child.states) state.destroy();
      for (const state of child.deferred) state.destroy();
    }
    this.exiting.clear();
  }
}

type ProjectionLike = {
  currentAnimation?: { state?: string };
  getStack?(): { lead?: { currentAnimation?: unknown } } | undefined;
};

/**
 * An exiting `layoutId` element stays until the element that took over its
 * id has finished animating from it. motion-dom points the exiting node's
 * `currentAnimation` at the new lead's animation, but if that lead is itself
 * replaced mid-flight, the animation is stopped and never cleared. Only wait
 * while the animation is still the stack lead's.
 */
function isLayoutHandoffPending(projection: unknown) {
  const node = projection as ProjectionLike | undefined;
  const animation = node?.currentAnimation;
  if (!animation || animation.state === 'finished') return false;
  const lead = node.getStack?.()?.lead;
  return !lead || lead === node || lead.currentAnimation === animation;
}

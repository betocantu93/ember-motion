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
import { ContextBlock } from './context.ts';
import { addBeforeRender } from './scheduler.ts';
import { layoutTracker } from './layout.ts';
import { mountStates, type MotionState } from './state.ts';

export type PresenceMode = 'sync' | 'wait' | 'popLayout';

export interface PresenceOptions {
  initial?: boolean;
  custom?: unknown;
  mode?: PresenceMode;
  onExitComplete?: () => void;
  anchorX?: 'left' | 'right';
  anchorY?: 'top' | 'bottom';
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
  /** Elements whose teardown waits for the exit to finish. */
  readonly deferred = new Set<MotionState>();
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

  makeContext(isPresent: boolean, initial: false | undefined): PresenceContextProps {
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
      if (state.props.layoutId !== undefined && isLayoutHandoffPending(state.projection)) return;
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
  private boxes = new WeakMap<Node, DOMRect & { offsetTop: number; offsetLeft: number }>();
  private removeBeforeRender?: () => void;
  isDestroyed = false;

  constructor(getOptions: () => PresenceOptions) {
    this.block = new ContextBlock('presence', this);
    this.getOptions = getOptions;
    // Children rendered with this presence's first render keep initial={false}.
    schedule('afterRender', () =>
      schedule('afterRender', () => {
        this.isInitialRender = false;
      }),
    );
  }

  get options(): PresenceOptions {
    return this.getOptions();
  }

  /**
   * The presence child (top-level node in this block) that holds `element`.
   */
  childFor(element: Element): PresenceChild | undefined {
    const root = this.block.childContaining(element);
    if (!root) return undefined;
    this.observe();
    if (this.options.mode === 'popLayout' && !this.removeBeforeRender) {
      this.removeBeforeRender = addBeforeRender(() => this.measureChildren());
    }

    let child = this.children.get(root);
    if (!child || child.isExiting) {
      const initial =
        this.isInitialRender && this.options.initial === false ? false : undefined;
      child = new PresenceChild(this, root, initial);
      this.children.set(root, child);
    }
    return child;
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
    for (const record of records) {
      record.removedNodes.forEach((node) => {
        this.removals.set(node, {
          prev: record.previousSibling,
          next: record.nextSibling,
        });
      });
    }
  }

  private measureChildren() {
    if (this.options.mode !== 'popLayout') return;
    for (const [root] of this.children) {
      if (root instanceof HTMLElement && root.isConnected) {
        const rect = root.getBoundingClientRect() as DOMRect & {
          offsetTop: number;
          offsetLeft: number;
        };
        rect.offsetTop = root.offsetTop;
        rect.offsetLeft = root.offsetLeft;
        this.boxes.set(root, rect);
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
  handleRemoval(state: MotionState): boolean {
    const child = state.presenceChild;
    if (!child || this.isDestroyed) return false;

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
    pending && this.record(pending);

    const removal = this.removals.get(child.root);
    if (!removal || !child.hasExitWork) return false;

    this.beginExit(child, removal);
    child.deferred.add(state);
    return true;
  }

  private beginExit(child: PresenceChild, removal: Removal) {
    const container = this.block.container!;
    const { root } = child;

    // Put the node back where it was.
    const { prev, next } = removal;
    if (next && next.parentNode === container) {
      container.insertBefore(root, next);
    } else if (prev && prev.parentNode === container) {
      container.insertBefore(root, prev.nextSibling);
    } else {
      container.insertBefore(root, this.block.end ?? null);
    }

    child.isExiting = true;
    this.exiting.add(child);
    this.children.delete(root);

    if (root instanceof HTMLElement) {
      root.setAttribute('data-motion-exiting', '');
      root.style.pointerEvents = 'none';
      if (this.options.mode === 'popLayout') this.pop(root);
    }

    const context = child.makeContext(false, undefined);
    child.context = context;

    for (const state of child.states) {
      const projection = state.projection;
      if (projection && state.props.layoutId !== undefined) {
        projection.isPresent = false;
        layoutTracker.willUpdate(state);
        if (!projection.relegate()) {
          frame.postRender(() => {
            projection.getStack()?.members.length || child.checkComplete();
          });
        }
      }
      state.setPresenceContext(context);
    }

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
    }
  }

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
  const lead = node!.getStack?.()?.lead;
  return !lead || lead === node || lead.currentAnimation === animation;
}


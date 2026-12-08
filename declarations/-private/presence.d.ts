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
import { type PresenceContextProps } from 'motion-dom';
import { ContextBlock } from './context.ts';
import { type MotionState } from './state.ts';
export type PresenceMode = 'sync' | 'wait' | 'popLayout';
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
export declare class PresenceChild {
    readonly id: string;
    readonly root: Node;
    readonly presence: Presence;
    /** Every motion element inside this child. */
    readonly states: Set<MotionState>;
    /** Members whose teardown waits for the exit to finish. */
    readonly deferred: Set<PresenceMember>;
    /** `usePresence` handles inside this child. */
    readonly listeners: Set<PresenceListener>;
    /** Nested `<AnimatePresence propagate>`s inside this child. */
    readonly nested: Set<Presence>;
    /** Exit animations to wait for, by id: true once complete. */
    readonly exits: Map<string | number, boolean>;
    context: PresenceContextProps;
    isExiting: boolean;
    isComplete: boolean;
    constructor(presence: Presence, root: Node, initial: false | undefined);
    makeContext(isPresent: boolean, initial: false | undefined): PresenceContextProps;
    /**
     * Whether anything inside needs to stay on screen as this child leaves.
     */
    get hasExitWork(): boolean;
    checkComplete(): void;
}
export declare class Presence {
    readonly block: ContextBlock<'presence', Presence>;
    private getOptions;
    isInitialRender: boolean;
    private children;
    private exiting;
    private waiting;
    private removals;
    private observer?;
    private observed?;
    private boxes;
    private removeBeforeRender?;
    isDestroyed: boolean;
    constructor(getOptions: () => PresenceOptions);
    /** Options as last read, for exits that outlive the component. */
    private lastOptions;
    /** Set once the `<AnimatePresence>` component is torn down. */
    isComponentDestroyed: boolean;
    get options(): PresenceOptions;
    /**
     * The presence child (top-level node in this block) that holds `element`.
     */
    childFor(element: Node): PresenceChild | undefined;
    /**
     * With `propagate`, join the presence child of the parent
     * `<AnimatePresence>` this one sits in, so its exit waits for ours.
     */
    parent?: Presence;
    parentChild?: PresenceChild;
    private unregisterFromParent?;
    readonly id: string;
    private connectParent;
    /** As a member of the parent presence child. */
    get presenceChild(): PresenceChild | undefined;
    /**
     * The parent presence child started to exit: every child of ours exits
     * too. They're still in the DOM, inside the parent's exiting node.
     */
    propagateExit(): void;
    private checkPropagatedExit;
    private observe;
    private record;
    private measureChildren;
    /**
     * In `mode="wait"`, entering children wait until every exit is done.
     */
    shouldWait(state: MotionState): boolean;
    /**
     * A motion element inside this presence was torn down. Returns `true` if
     * its teardown is deferred until its exit animation completes.
     */
    handleRemoval(state: PresenceMember): boolean;
    private beginExit;
    private pop;
    completeExit(child: PresenceChild): void;
    private pendingDestroy;
    private releaseWaiting;
    destroy(): void;
}
//# sourceMappingURL=presence.d.ts.map
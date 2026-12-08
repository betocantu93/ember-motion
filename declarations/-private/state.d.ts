import { type IProjectionNode, type PresenceContextProps, type VisualElement } from 'motion-dom';
import type { MotionProps } from './types.ts';
import type { Presence, PresenceChild } from './presence.ts';
import { type MotionConfigValue } from './config.ts';
import type { LayoutGroupValue } from './layout-group.ts';
/**
 * The motion state of every mounted element.
 */
export declare const stateByElement: WeakMap<Element, MotionState>;
/**
 * Props that are passed to the VisualElement but never written to the DOM.
 */
type Props = MotionProps & Record<string, unknown>;
/**
 * Glimmer's `(hash)` and `(array)` read their values lazily. Copy them into
 * plain objects, which consumes every tracked value they hold (so the
 * modifier updates when any of them change), and gives Motion fresh
 * objects to compare against the previous render's.
 */
export declare function snapshotValue(value: unknown, depth?: number): unknown;
interface TreeVariants {
    initial?: unknown;
    animate?: unknown;
}
export declare class MotionState {
    element: HTMLElement | SVGElement;
    props: Props;
    /** The props as passed in, before config and aliases are merged. */
    rawProps: Props;
    /** The live (lazily read) args, for reads before Glimmer re-renders. */
    liveArgs?: Record<string, unknown>;
    parent?: MotionState;
    /** Motion states whose closest motion ancestor is this one. */
    childStates: Set<MotionState>;
    /**
     * The variant labels children inherited at the last create/update, to
     * tell when they change.
     */
    treeKey: string;
    visualElement?: VisualElement<HTMLElement | SVGElement>;
    presence?: Presence;
    presenceChild?: PresenceChild;
    presenceContext: PresenceContextProps | null;
    config: MotionConfigValue;
    private configBlocks;
    layoutGroup?: LayoutGroupValue;
    isCreated: boolean;
    /** Mounted taking over an existing layoutId lead (see create()). */
    private isLayoutTakeover;
    isMounted: boolean;
    isDestroyed: boolean;
    /** Waiting for `<AnimatePresence mode="wait">` to finish exiting. */
    isWaiting: boolean;
    /** The `@style` values last written to the element, by key. */
    private staticStyles;
    /** Keys the VisualElement rendered on mount, which it owns from then on. */
    private mountedValueKeys;
    private setAttributes;
    constructor(element: HTMLElement | SVGElement, props: Props);
    /**
     * The variant labels this element's children inherit.
     */
    get treeVariants(): TreeVariants;
    private resolveContext;
    /**
     * Merge config, aliases and the layout group's id into the props that
     * the VisualElement reads.
     */
    private buildProps;
    /**
     * Phase 1, parents first: find context and create the VisualElement.
     */
    create(): void;
    /**
     * Phase 2, children first: attach to the element and write the first
     * styles, before the browser paints.
     */
    mount(): void;
    /**
     * Phase 3, children first: start the animations to `animate`.
     */
    animateOnMount(): void;
    finishMount(): void;
    /**
     * New args from the modifier.
     */
    setProps(rawProps: Props): void;
    /**
     * Apply new props after Glimmer has re-rendered. Returns whether the
     * variant labels this element's children inherit changed.
     *
     * Like React's commit, every element's props are applied (parents first)
     * before any element diffs its animations (`animateUpdate`, children
     * first), so animation state reads its parent's latest props.
     */
    update(): boolean;
    /**
     * Diff the animation props applied by `update()` and start animations.
     */
    animateUpdate(): void;
    /**
     * Called with a new presence context while exiting or re-entering.
     */
    setPresenceContext(context: PresenceContextProps): void;
    /**
     * The modifier was torn down. Inside `<AnimatePresence>`, the element may
     * be kept around to animate out first.
     */
    willDestroy(): void;
    /**
     * Unmount for good.
     */
    destroy(): void;
    /**
     * Port of framer-motion's makeLatestValues: the values the element
     * renders with on mount.
     */
    private makeLatestValues;
    /**
     * `@style` values that aren't motion values or transforms are written
     * straight to the element, as React would render them.
     */
    private applyStaticStyles;
    private applyAttributes;
    get projection(): IProjectionNode | undefined;
}
/**
 * Mount freshly created states: children first, as React's effects run.
 */
export declare function mountStates(states: MotionState[]): void;
export {};
//# sourceMappingURL=state.d.ts.map
import { type FollowValueOptions, type MotionScope, type ScopeOptions, type ScopeSetup, type DragControlOptions, type LegacyAnimationControls, type MotionValue, type MotionValueEventCallbacks, type SpringOptions, type TransformOptions, type VisualElementDragControls } from 'motion-dom';
import { type ScrollOffsetValue } from './scroll-range.ts';
type Owner = object;
/**
 * A reference to an element, set by using the ref as a modifier:
 *
 * ```gjs
 * container = createRef();
 * <template><div {{this.container}}></div></template>
 * ```
 *
 * Refs are `{ current }` objects, so they can be passed anywhere Motion
 * accepts a React ref, like `@dragConstraints`.
 */
export declare class MotionRef<E extends Element = HTMLElement> {
    current: E | null;
    /** Running animations started by `useAnimate`'s scoped `animate`. */
    animations: {
        stop(): void;
    }[];
    private listeners?;
    constructor();
    /** Called whenever the element is attached or detached. */
    onChange(listener: (element: E | null) => void): () => boolean | undefined;
    /** @internal */
    set(element: E | null): void;
}
/**
 * A `MotionRef`, typed so Glint accepts it in modifier position.
 */
export type ElementRef<E extends Element = HTMLElement> = MotionRef<E> & ((element: E) => void);
export declare function createRef<E extends Element = HTMLElement>(): ElementRef<E>;
type RefLike<E extends Element = Element> = MotionRef<E> | {
    current: E | null;
};
/**
 * Create a motion value. Pass an owner to destroy it with the owner.
 */
export declare function useMotionValue<T>(initial: T, owner?: Owner): MotionValue<T>;
type Transformer<I, O> = (input: I) => O;
/**
 * Create a motion value that transforms the output of others.
 *
 * - `useTransform(x, [0, 100], [0, 1])` maps from one range to another.
 * - `useTransform(x, [0, 100], { opacity: [0, 1], scale: [0.5, 1] })` maps
 *   to several output ranges at once, returning an object of motion values.
 * - `useTransform(x, (latest) => latest * 2)` transforms with a function.
 * - `useTransform([x, y], ([x, y]) => x + y)` combines several values.
 * - `useTransform(() => x.get() * 2)` derives from any motion values read.
 *
 * React re-runs hooks with new arguments on every render. In Ember, to
 * point a transform at a new value or range, create a new one (for
 * instance in a `@cached` getter): `<motion.div @style=...>` accepts new
 * motion values.
 */
export declare function useTransform<O>(transformer: () => O): MotionValue<O>;
export declare function useTransform<I, O>(value: MotionValue<I>, transformer: Transformer<I, O>): MotionValue<O>;
export declare function useTransform<I, O>(values: MotionValue<I>[], transformer: Transformer<I[], O>): MotionValue<O>;
export declare function useTransform<T extends Record<string, unknown[]>>(value: MotionValue<number>, inputRange: number[], outputMap: T, options?: TransformOptions<T[keyof T][number]>): {
    [K in keyof T]: MotionValue<T[K][number]>;
};
export declare function useTransform<O>(value: MotionValue<number>, inputRange: number[], outputRange: O[], options?: TransformOptions<O>): MotionValue<O>;
/**
 * A motion value that animates to its target with a spring. Pass a number
 * to create one, or a motion value to follow. Pass an owner to stop
 * following the source when the owner is destroyed.
 */
type UseSpringOptions = SpringOptions & Pick<FollowValueOptions, 'skipInitialAnimation'>;
export declare function useSpring(source: number | MotionValue<number>, options?: UseSpringOptions, owner?: Owner): MotionValue<number>;
export declare function useSpring(source: string | MotionValue<string>, options?: UseSpringOptions, owner?: Owner): MotionValue<string>;
export declare function useSpring<T extends number | string>(source: T | MotionValue<T>, options?: UseSpringOptions, owner?: Owner): MotionValue<T>;
/**
 * A motion value that animates to its target with any transition (spring
 * by default, or tween, inertia, keyframes). Pass a number to create one,
 * or a motion value to follow. Pass an owner to stop following the source
 * when the owner is destroyed.
 *
 * ```js
 * y = useFollowValue(this.x, { type: 'tween', duration: 0.5 }, this);
 * ```
 */
export declare function useFollowValue(source: number | MotionValue<number>, options?: FollowValueOptions, owner?: Owner): MotionValue<number>;
export declare function useFollowValue(source: string | MotionValue<string>, options?: FollowValueOptions, owner?: Owner): MotionValue<string>;
export declare function useFollowValue<T extends number | string>(source: T | MotionValue<T>, options?: FollowValueOptions, owner?: Owner): MotionValue<T>;
/**
 * Combine motion values into a string:
 * `useMotionTemplate\`blur(${blur}px)\``.
 */
export declare function useMotionTemplate(fragments: TemplateStringsArray, ...values: Array<MotionValue | number | string>): MotionValue<string>;
/**
 * A motion value that tracks another's velocity.
 */
export declare function useVelocity(value: MotionValue<number>, owner?: Owner): MotionValue<number>;
/**
 * A motion value that updates with the time, in milliseconds, since it was
 * created.
 */
export declare function useTime(owner: Owner): MotionValue<number>;
/**
 * Subscribe to a motion value's events until the owner is destroyed.
 */
export declare function useMotionValueEvent<V, E extends keyof MotionValueEventCallbacks<V>>(owner: Owner, value: MotionValue<V>, event: E, callback: MotionValueEventCallbacks<V>[E]): VoidFunction;
/**
 * A motion value's latest value, as tracked state for templates and getters.
 *
 * ```js
 * progress = trackedValue(this, this.scrollYProgress);
 * get percent() { return Math.round(this.progress.current * 100) }
 * ```
 */
export declare function trackedValue<V>(owner: Owner, value: MotionValue<V>): TrackedValue<V>;
declare class TrackedValue<V> {
    current: V;
    constructor(initial: V);
}
/**
 * Run a callback every frame, with the time since it started and the
 * time since the last frame, until the owner is destroyed.
 */
export declare function useAnimationFrame(owner: Owner, callback: (time: number, delta: number) => void): void;
export interface UseScrollOptions {
    /** The scrollable element to track. Defaults to the page. */
    container?: RefLike<HTMLElement>;
    /** Track this element's progress through the container. */
    target?: RefLike<HTMLElement>;
    /** Where the target and container meet: e.g. `["start end", "end start"]`. */
    offset?: ScrollOffsetValue;
    axis?: 'x' | 'y';
    /** Also update when the container's content changes size. */
    trackContentSize?: boolean;
}
/**
 * Motion values for scroll position and progress.
 */
export declare function useScroll(owner: Owner, options?: UseScrollOptions): {
    scrollX: MotionValue<number>;
    scrollY: MotionValue<number>;
    scrollXProgress: MotionValue<number>;
    scrollYProgress: MotionValue<number>;
    /**
     * The maximum scroll offset of each axis, so the distance from the end
     * of the container is `scrollYLength.get() - scrollY.get()`.
     */
    scrollXLength: MotionValue<number>;
    scrollYLength: MotionValue<number>;
};
export interface UseInViewOptions {
    root?: RefLike;
    margin?: string;
    amount?: 'some' | 'all' | number;
    once?: boolean;
    initial?: boolean;
}
export declare class InViewState {
    isInView: boolean;
    constructor(initial: boolean);
    /** Alias of `isInView`. */
    get current(): boolean;
}
/**
 * Tracks whether an element is in the viewport.
 *
 * ```js
 * ref = createRef();
 * inView = useInView(this, this.ref, { once: true });
 * ```
 */
export declare function useInView(owner: Owner, ref: RefLike, options?: UseInViewOptions): InViewState;
/**
 * A scoped `animate` function. Selectors are scoped to the element the
 * scope ref is attached to, and every animation is stopped when the owner
 * is destroyed.
 *
 * ```gjs
 * class Example extends Component {
 *   animation = useAnimate(this);
 *   scope = this.animation[0];
 *   go = () => this.animation[1]('li', { opacity: 1 });
 *   <template><ul {{this.scope}}>...</ul></template>
 * }
 * ```
 */
export declare function useAnimate<E extends Element = HTMLElement>(owner: Owner): readonly [ElementRef<E>, {
    (sequence: import("motion").AnimationSequence, options?: Omit<import("motion").TimelineOptions, "scope">): import("motion").Timeline;
    (value: string | MotionValue<string>, keyframes: string | import("motion-dom").UnresolvedValueKeyframe<string>[], options?: import("motion-dom").ValueAnimationTransition<string>): import("motion").Timeline;
    (value: number | MotionValue<number>, keyframes: number | import("motion-dom").UnresolvedValueKeyframe<number>[], options?: import("motion-dom").ValueAnimationTransition<number>): import("motion").Timeline;
    <V extends string | number>(value: V | MotionValue<V>, keyframes: V | import("motion-dom").UnresolvedValueKeyframe<V>[], options?: import("motion-dom").ValueAnimationTransition<V>): import("motion").Timeline;
    (element: import("motion-dom").ElementOrSelector, keyframes: import("motion-dom").DOMKeyframesDefinition, options?: import("motion-dom").AnimationOptions): import("motion").Timeline;
    <O extends {}>(object: O | O[], keyframes: import("motion").ObjectTarget<O>, options?: import("motion-dom").AnimationOptions): import("motion").Timeline;
}];
export declare class ScopeMotionState {
    /** The active scope, for `run()` and `bind()` in event handlers. */
    current: MotionScope | null;
    /** @internal */
    restartScope?: () => void;
    /**
     * Cancel the scope and run setup again (React's `deps` changing).
     */
    restart(): void;
}
/**
 * Run `setup` in a `scopeMotion()` scope rooted at `ref`'s element, so
 * selectors resolve inside it. The scope is cancelled when the owner is
 * destroyed, the element changes or `restart()` is called, which stops
 * everything started in it and restores inline styles.
 *
 * ```js
 * ref = createRef();
 * scope = useScopeMotion(this, this.ref, () => {
 *   inView('li', (el) => animate(el, { opacity: 1 }));
 * });
 * ```
 */
export declare function useScopeMotion(owner: Owner, ref: RefLike | null | undefined, setup: ScopeSetup, options?: ScopeOptions): ScopeMotionState;
/**
 * Imperative controls for `@animate`, for orchestrating several elements.
 * (Motion for React's `useAnimation`/`useAnimationControls`.)
 */
export declare function animationControls(): LegacyAnimationControls;
export declare function useAnimationControls(owner: Owner): LegacyAnimationControls;
export declare const useAnimation: typeof useAnimationControls;
/**
 * Start dragging an element from another element's pointer event:
 *
 * ```gjs
 * dragControls = new DragControls();
 * <div {{on "pointerdown" this.startDrag}}></div>
 * <motion.div @drag="x" @dragControls={{this.dragControls}} />
 * ```
 */
export declare class DragControls {
    private componentControls;
    subscribe(controls: VisualElementDragControls): () => void;
    start(event: PointerEvent, options?: DragControlOptions): void;
    cancel(): void;
    stop(): void;
}
export declare function useDragControls(): DragControls;
declare class ReducedMotionState {
    current: boolean;
}
/**
 * Whether the device is set to reduce motion, as tracked state that
 * updates when the setting changes.
 */
export declare function useReducedMotion(owner?: Owner): ReducedMotionState;
declare class CycleState<T> {
    index: number;
    items: T[];
    constructor(items: T[]);
    get current(): T;
    /** Move to the next item, or jump to `index`. */
    cycle: (next?: number) => void;
}
/**
 * Cycle through a list of states, like animation variants.
 *
 * ```js
 * x = useCycle(0, 50, 100);
 * // this.x.current, this.x.cycle()
 * ```
 */
export declare function useCycle<T>(...items: T[]): CycleState<T>;
export {};
//# sourceMappingURL=hooks.d.ts.map
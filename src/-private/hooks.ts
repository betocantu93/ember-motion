/**
 * Ember equivalents of Motion for React's hooks.
 *
 * React ties a hook's lifetime to the component that calls it. In Ember the
 * equivalent is a destroyable owner, usually the component (`this`): each
 * function that subscribes to something takes the owner as its first
 * argument and cleans up when the owner is destroyed.
 *
 * Several are ported from framer-motion (MIT, Copyright (c) 2018 Framer B.V.).
 */
import { registerDestructor } from '@ember/destroyable';
import { schedule } from '@ember/runloop';
import { tracked } from '@glimmer/tracking';
import { capabilities, setModifierManager } from '@ember/modifier';
import {
  animateVisualElement,
  cancelFrame,
  frame,
  hasReducedMotionListener,
  initPrefersReducedMotion,
  mapValue,
  motionValue,
  prefersReducedMotion,
  setTarget,
  attachSpring,
  attachFollow,
  isMotionValue,
  type FollowValueOptions,
  transformValue,
  bindAccelerate,
  cancelMicrotask,
  microtask,
  supportsScrollTimeline,
  supportsViewTimeline,
  type AnimationPlaybackControls,
  type MotionScope,
  type ScopeOptions,
  type ScopeSetup,
  scopeMotion,
  type DragControlOptions,
  type FrameData,
  type LegacyAnimationControls,
  type MotionValue,
  type MotionValueEventCallbacks,
  type SpringOptions,
  type TransformOptions,
  type VisualElement,
  type VisualElementDragControls,
} from 'motion-dom';
import { createScopedAnimate, inView, scroll } from 'motion';
import { wrap } from 'motion-utils';
import {
  hasViewTimelineRange,
  type ScrollOffsetValue,
} from './scroll-range.ts';
import { findBlock } from './context.ts';
import type { MotionConfigValue } from './config.ts';

type Owner = object;

/* -------------------------------------------------------------------- */
/* Refs                                                                 */
/* -------------------------------------------------------------------- */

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
export class MotionRef<E extends Element = HTMLElement> {
  current: E | null = null;
  /** Running animations started by `useAnimate`'s scoped `animate`. */
  animations: { stop(): void }[] = [];
  private listeners?: Set<(element: E | null) => void>;

  constructor() {
    // `current` is an own property, which Motion checks for refs.
    this.current = null;
  }

  /** Called whenever the element is attached or detached. */
  onChange(listener: (element: E | null) => void) {
    (this.listeners ||= new Set()).add(listener);
    return () => this.listeners?.delete(listener);
  }

  /** @internal */
  set(element: E | null) {
    this.current = element;
    this.listeners?.forEach((listener) => listener(element));
  }
}

interface RefBucket {
  ref: MotionRef<Element>;
  element: Element;
}

setModifierManager(
  () => ({
    capabilities: capabilities('3.22'),
    createModifier(ref: MotionRef<Element>) {
      return { ref };
    },
    installModifier(bucket: RefBucket, element: Element) {
      bucket.element = element;
      bucket.ref.set(element);
    },
    updateModifier() {},
    destroyModifier(bucket: RefBucket) {
      if (bucket.ref.current === bucket.element) bucket.ref.set(null);
    },
  }),
  MotionRef.prototype,
);

/**
 * A `MotionRef`, typed so Glint accepts it in modifier position.
 */
export type ElementRef<E extends Element = HTMLElement> = MotionRef<E> &
  ((element: E) => void);

export function createRef<E extends Element = HTMLElement>(): ElementRef<E> {
  return new MotionRef<E>() as ElementRef<E>;
}

type RefLike<E extends Element = Element> =
  MotionRef<E> | { current: E | null };

/**
 * Wait until every given ref has an element, then run `start`. Its cleanup
 * runs when a ref changes (and it starts again) or the owner is destroyed.
 */
function whenRefsReady(
  owner: Owner,
  refs: (RefLike | undefined)[],
  start: () => (() => void) | void,
  /** Runs on every restart, even while a ref is still empty. */
  onRestart?: () => void,
) {
  let cleanup: (() => void) | void;
  let isDestroyed = false;

  const restart = () => {
    cleanup?.();
    cleanup = undefined;
    if (isDestroyed) return;
    onRestart?.();
    if (refs.some((ref) => ref && !ref.current)) return;
    cleanup = start();
  };

  // Restart once per render, however many refs changed.
  let isScheduled = false;
  const scheduleRestart = () => {
    if (isScheduled) return;
    isScheduled = true;
    // eslint-disable-next-line ember/no-runloop -- effects run after the owner renders, like React's useEffect
    schedule('afterRender', () => {
      isScheduled = false;
      restart();
    });
  };

  const unsubscribes = refs.map((ref) =>
    ref instanceof MotionRef ? ref.onChange(scheduleRestart) : undefined,
  );

  // Elements are attached as the owner renders.
  scheduleRestart();

  registerDestructor(owner, () => {
    isDestroyed = true;
    cleanup?.();
    unsubscribes.forEach((u) => u?.());
  });

  return restart;
}

/* -------------------------------------------------------------------- */
/* Motion values                                                        */
/* -------------------------------------------------------------------- */

/**
 * Create a motion value. Pass an owner to destroy it with the owner.
 */
export function useMotionValue<T>(initial: T, owner?: Owner): MotionValue<T> {
  const value = motionValue(initial);
  if (owner) registerDestructor(owner, () => value.destroy());
  return value;
}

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
export function useTransform<O>(transformer: () => O): MotionValue<O>;
export function useTransform<I, O>(
  value: MotionValue<I>,
  transformer: Transformer<I, O>,
): MotionValue<O>;
export function useTransform<I, O>(
  values: MotionValue<I>[],
  transformer: Transformer<I[], O>,
): MotionValue<O>;
export function useTransform<T extends Record<string, unknown[]>>(
  value: MotionValue<number>,
  inputRange: number[],
  outputMap: T,
  options?: TransformOptions<T[keyof T][number]>,
): { [K in keyof T]: MotionValue<T[K][number]> };
export function useTransform<O>(
  value: MotionValue<number>,
  inputRange: number[],
  outputRange: O[],
  options?: TransformOptions<O>,
): MotionValue<O>;
export function useTransform(
  input: unknown,
  inputRangeOrTransformer?: unknown,
  outputRangeOrMap?: unknown[] | Record<string, unknown[]>,
  options?: TransformOptions<unknown>,
): MotionValue<unknown> | Record<string, MotionValue<unknown>> {
  if (typeof input === 'function') {
    return transformValue(input as () => unknown);
  }
  if (typeof inputRangeOrTransformer === 'function') {
    const transformer = inputRangeOrTransformer as (v: unknown) => unknown;
    if (Array.isArray(input)) {
      const values = input as MotionValue<unknown>[];
      return transformValue(() => transformer(values.map((v) => v.get())));
    }
    const value = input as MotionValue<unknown>;
    return transformValue(() => transformer(value.get()));
  }

  const inputRange = inputRangeOrTransformer as number[];

  // An output map: one motion value per key (framer-motion's useMapTransform).
  if (outputRangeOrMap && !Array.isArray(outputRangeOrMap)) {
    const output: Record<string, MotionValue<unknown>> = {};
    for (const key of Object.keys(outputRangeOrMap)) {
      output[key] = useTransform(
        input as MotionValue<number>,
        inputRange,
        outputRangeOrMap[key]!,
        options,
      );
    }
    return output;
  }

  const outputRange = outputRangeOrMap as unknown[];
  const result = mapValue<unknown>(
    input as MotionValue<number>,
    inputRange,
    outputRange,
    options,
  );

  /**
   * Propagate a hardware-accelerated input (e.g. scroll progress from
   * `useScroll`) through range transforms, as framer-motion does.
   * WAAPI fills missing 0 and 1 offsets with the underlying value, so hold
   * the end values to match the clamped transform.
   */
  const inputAccelerate = (input as MotionValue).accelerate;
  if (
    inputAccelerate &&
    !inputAccelerate.isTransformed &&
    options?.clamp !== false &&
    // WAAPI can't call a mixer
    !options?.mixer
  ) {
    const ease = options?.ease;
    result.accelerate = {
      ...inputAccelerate,
      times: [0, ...inputRange, 1],
      keyframes: [
        outputRange[0],
        ...outputRange,
        outputRange[outputRange.length - 1],
      ],
      isTransformed: true,
      ...(ease
        ? { ease: Array.isArray(ease) ? [ease[0], ...ease] : ease }
        : {}),
    } as never;
  }

  return result;
}

/**
 * A motion value that animates to its target with a spring. Pass a number
 * to create one, or a motion value to follow. Pass an owner to stop
 * following the source when the owner is destroyed.
 */
type UseSpringOptions = SpringOptions &
  Pick<FollowValueOptions, 'skipInitialAnimation'>;

// Overloads keep `useSpring(0)` a MotionValue<number>, not MotionValue<0>.
export function useSpring(
  source: number | MotionValue<number>,
  options?: UseSpringOptions,
  owner?: Owner,
): MotionValue<number>;
export function useSpring(
  source: string | MotionValue<string>,
  options?: UseSpringOptions,
  owner?: Owner,
): MotionValue<string>;
export function useSpring<T extends number | string>(
  source: T | MotionValue<T>,
  options?: UseSpringOptions,
  owner?: Owner,
): MotionValue<T>;
export function useSpring<T extends number | string>(
  source: T | MotionValue<T>,
  options?: UseSpringOptions,
  owner?: Owner,
): MotionValue<T> {
  return useFollow(source, options ?? {}, attachSpring as never, owner);
}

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
export function useFollowValue(
  source: number | MotionValue<number>,
  options?: FollowValueOptions,
  owner?: Owner,
): MotionValue<number>;
export function useFollowValue(
  source: string | MotionValue<string>,
  options?: FollowValueOptions,
  owner?: Owner,
): MotionValue<string>;
export function useFollowValue<T extends number | string>(
  source: T | MotionValue<T>,
  options?: FollowValueOptions,
  owner?: Owner,
): MotionValue<T>;
export function useFollowValue<T extends number | string>(
  source: T | MotionValue<T>,
  options?: FollowValueOptions,
  owner?: Owner,
): MotionValue<T> {
  return useFollow(source, options ?? {}, attachFollow as never, owner);
}

function useFollow<T extends number | string, O>(
  source: T | MotionValue<T>,
  options: O,
  attach: (
    value: MotionValue<T>,
    source: T | MotionValue<T>,
    options: O,
  ) => () => void,
  owner?: Owner,
): MotionValue<T> {
  const value = motionValue<T>(
    isMotionValue(source) ? (source.get() as T) : (source as T),
  );
  const detach = attach(value, source, options);
  if (owner) {
    registerDestructor(owner, () => {
      detach();
      value.destroy();
    });
  }
  return value;
}

/**
 * Combine motion values into a string:
 * `useMotionTemplate\`blur(${blur}px)\``.
 */
export function useMotionTemplate(
  fragments: TemplateStringsArray,
  ...values: Array<MotionValue | number | string>
): MotionValue<string> {
  return transformValue(() => {
    let output = '';
    for (let i = 0; i < fragments.length; i++) {
      output += fragments[i];
      const value = values[i];
      if (value !== undefined) {
        output +=
          typeof value === 'object' && 'get' in value ? value.get() : value;
      }
    }
    return output;
  });
}

/**
 * A motion value that tracks another's velocity.
 */
export function useVelocity(
  value: MotionValue<number>,
  owner?: Owner,
): MotionValue<number> {
  const velocity = motionValue(value.getVelocity());
  const updateVelocity = () => {
    const latest = value.getVelocity();
    velocity.set(latest);
    if (latest) frame.update(updateVelocity);
  };
  const unsubscribe = value.on('change', () => {
    frame.update(updateVelocity, false, true);
  });
  if (owner) {
    registerDestructor(owner, () => {
      unsubscribe();
      cancelFrame(updateVelocity);
    });
  }
  return velocity;
}

/**
 * A motion value that updates with the time, in milliseconds, since it was
 * created.
 */
export function useTime(owner: Owner): MotionValue<number> {
  const time = motionValue(0);
  useAnimationFrame(owner, (t) => time.set(t));
  return time;
}

/**
 * Subscribe to a motion value's events until the owner is destroyed.
 */
export function useMotionValueEvent<
  V,
  E extends keyof MotionValueEventCallbacks<V>,
>(
  owner: Owner,
  value: MotionValue<V>,
  event: E,
  callback: MotionValueEventCallbacks<V>[E],
) {
  const unsubscribe = value.on(event, callback);
  registerDestructor(owner, unsubscribe);
  return unsubscribe;
}

/**
 * A motion value's latest value, as tracked state for templates and getters.
 *
 * ```js
 * progress = trackedValue(this, this.scrollYProgress);
 * get percent() { return Math.round(this.progress.current * 100) }
 * ```
 */
export function trackedValue<V>(owner: Owner, value: MotionValue<V>) {
  const state = new TrackedValue(value.get());
  useMotionValueEvent(owner, value, 'change', (latest: V) => {
    state.current = latest;
  });
  return state;
}

class TrackedValue<V> {
  @tracked current: V;
  constructor(initial: V) {
    this.current = initial;
  }
}

/* -------------------------------------------------------------------- */
/* Frames                                                               */
/* -------------------------------------------------------------------- */

/**
 * Run a callback every frame, with the time since it started and the
 * time since the last frame, until the owner is destroyed.
 */
export function useAnimationFrame(
  owner: Owner,
  callback: (time: number, delta: number) => void,
) {
  let initialTimestamp = 0;
  const provideTimeSinceStart = ({ timestamp, delta }: FrameData) => {
    if (!initialTimestamp) initialTimestamp = timestamp;
    callback(timestamp - initialTimestamp, delta);
  };
  frame.update(provideTimeSinceStart, true);
  registerDestructor(owner, () => cancelFrame(provideTimeSinceStart));
}

/* -------------------------------------------------------------------- */
/* Scroll and viewport                                                  */
/* -------------------------------------------------------------------- */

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

const isRefPending = (ref?: RefLike) => Boolean(ref && !ref.current);

const isWebKit = () =>
  typeof navigator !== 'undefined' &&
  navigator.vendor === 'Apple Computer, Inc.';

/**
 * Where native ScrollTimeline/ViewTimeline is available, scroll progress
 * values carry an `accelerate` config, so motion elements (and range
 * `useTransform`s of them) animate on the compositor. Ported from
 * framer-motion's `useScroll`.
 */
function canAccelerateScroll(target?: RefLike, offset?: ScrollOffsetValue) {
  if (typeof window === 'undefined') return false;
  // WebKit's scroll timelines are new (Safari 26) and left these
  // animations unstyled there, so Safari, and every iOS browser, tracks
  // scroll from JS like browsers without them.
  if (isWebKit()) return false;
  return target
    ? supportsViewTimeline() && hasViewTimelineRange(offset)
    : supportsScrollTimeline() && !offset;
}

function makeAccelerateConfig(
  axis: 'x' | 'y',
  options: Omit<UseScrollOptions, 'container' | 'target'>,
  container?: RefLike<HTMLElement>,
  target?: RefLike<HTMLElement>,
) {
  return {
    bind: bindAccelerate,
    factory: (animation: AnimationPlaybackControls) => {
      let cleanup: (() => void) | undefined;
      // Refs may attach after the motion element mounts; wait for them
      // rather than attaching to the page scroll.
      const start = () => {
        if (isRefPending(container) || isRefPending(target)) {
          microtask.read(start);
          return;
        }
        const scrollOptions = {
          ...options,
          axis,
          container: container?.current || undefined,
          target: target?.current || undefined,
        };
        try {
          cleanup = scroll(animation, scrollOptions as never);
        } catch {
          // A browser that refuses the native timeline still gets the
          // value: an explicit offset makes scroll() track it from JS.
          cleanup = scroll(animation, {
            ...scrollOptions,
            offset: scrollOptions.offset ?? [
              [0, 0],
              [1, 1],
            ],
          } as never);
        }
      };
      microtask.read(start);
      return () => {
        cancelMicrotask(start);
        cleanup?.();
      };
    },
    times: [0, 1],
    keyframes: [0, 1],
    ease: (v: number) => v,
    duration: 1,
  };
}

/**
 * Motion values for scroll position and progress.
 */
export function useScroll(owner: Owner, options: UseScrollOptions = {}) {
  const values = {
    scrollX: motionValue(0),
    scrollY: motionValue(0),
    scrollXProgress: motionValue(0),
    scrollYProgress: motionValue(0),
    /**
     * The maximum scroll offset of each axis, so the distance from the end
     * of the container is `scrollYLength.get() - scrollY.get()`.
     */
    scrollXLength: motionValue(0),
    scrollYLength: motionValue(0),
  };
  const { container, target, ...rest } = options;

  if (canAccelerateScroll(target, rest.offset)) {
    values.scrollXProgress.accelerate = makeAccelerateConfig(
      'x',
      rest,
      container,
      target,
    );
    values.scrollYProgress.accelerate = makeAccelerateConfig(
      'y',
      rest,
      container,
      target,
    );
  }

  whenRefsReady(owner, [container, target], () =>
    scroll(
      (
        _progress: number,
        { x, y }: { x: AxisScrollInfo; y: AxisScrollInfo },
      ) => {
        values.scrollX.set(x.current);
        values.scrollXProgress.set(x.progress);
        values.scrollXLength.set(x.scrollLength);
        values.scrollY.set(y.current);
        values.scrollYProgress.set(y.progress);
        values.scrollYLength.set(y.scrollLength);
      },
      {
        ...rest,
        container: container?.current ?? undefined,
        target: target?.current ?? undefined,
      } as never,
    ),
  );

  return values;
}

interface AxisScrollInfo {
  current: number;
  progress: number;
  scrollLength: number;
}

export interface UseInViewOptions {
  root?: RefLike;
  margin?: string;
  amount?: 'some' | 'all' | number;
  once?: boolean;
  initial?: boolean;
}

export class InViewState {
  @tracked isInView: boolean;
  constructor(initial: boolean) {
    this.isInView = initial;
  }
  /** Alias of `isInView`. */
  get current() {
    return this.isInView;
  }
}

/**
 * Tracks whether an element is in the viewport.
 *
 * ```js
 * ref = createRef();
 * inView = useInView(this, this.ref, { once: true });
 * ```
 */
export function useInView(
  owner: Owner,
  ref: RefLike,
  options: UseInViewOptions = {},
) {
  const { root, margin, amount, once = false, initial = false } = options;
  const state = new InViewState(initial);
  // Only write when the value changes, so templates don't re-render.
  const setInView = (isInView: boolean) => {
    if (state.isInView !== isInView) state.isInView = isInView;
  };
  // The element last observed (`undefined` before the first check).
  let observed: Element | null | undefined;

  whenRefsReady(
    owner,
    [ref, root],
    () => {
      if (once && state.isInView) return;
      return inView(
        ref.current,
        () => {
          setInView(true);
          return once ? undefined : () => setInView(false);
        },
        {
          root: root?.current ?? undefined,
          margin: margin as never,
          amount,
        },
      );
    },
    () => {
      // Like framer-motion: when the observed element is removed or
      // swapped for another, it's no longer known to be in view.
      if (observed !== undefined && ref.current !== observed && !once)
        setInView(false);
      observed = ref.current;
    },
  );

  return state;
}

/* -------------------------------------------------------------------- */
/* Animation                                                            */
/* -------------------------------------------------------------------- */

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
export function useAnimate<E extends Element = HTMLElement>(owner: Owner) {
  const scope = createRef<E>();
  const scopedAnimate = createScopedAnimate({ scope: scope as never });
  /**
   * React reads `<MotionConfig>`'s `reducedMotion` and `skipAnimations`
   * from context when the hook runs. Here the scope element finds its
   * `<MotionConfig>` through the DOM, so read it when animating.
   */
  const animate = ((...args: unknown[]) => {
    const config = scope.current
      ? findBlock<MotionConfigValue>(scope.current, 'config')?.value
      : undefined;
    // As in React, motion isn't reduced unless a `<MotionConfig>` asks.
    const mode = config?.reducedMotion ?? 'never';
    const reduceMotion =
      mode === 'always'
        ? true
        : mode === 'never'
          ? false
          : prefersReducedMotionNow() || undefined;
    const skipAnimations = config?.skipAnimations;
    if (reduceMotion === undefined && skipAnimations === undefined) {
      return (scopedAnimate as (...a: unknown[]) => unknown)(...args);
    }
    // Read by timelines created with this scope.
    Object.assign(scope, { reduceMotion, skipAnimations });
    const configured = createScopedAnimate({
      scope: scope as never,
      reduceMotion,
      skipAnimations,
    });
    return (configured as (...a: unknown[]) => unknown)(...args);
  }) as typeof scopedAnimate;
  registerDestructor(owner, () => {
    scope.animations.forEach((animation) => animation.stop());
    scope.animations.length = 0;
  });
  return [scope, animate] as const;
}

export class ScopeMotionState {
  /** The active scope, for `run()` and `bind()` in event handlers. */
  @tracked current: MotionScope | null = null;
  /** @internal */
  restartScope?: () => void;
  /**
   * Cancel the scope and run setup again (React's `deps` changing).
   */
  restart() {
    this.restartScope?.();
  }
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
export function useScopeMotion(
  owner: Owner,
  ref: RefLike | null | undefined,
  setup: ScopeSetup,
  options?: ScopeOptions,
): ScopeMotionState {
  const state = new ScopeMotionState();

  state.restartScope = whenRefsReady(owner, ref ? [ref] : [], () => {
    const current = scopeMotion(ref?.current || undefined, setup, options);
    state.current = current;
    return () => {
      current.cancel();
      if (state.current === current) state.current = null;
    };
  });

  return state;
}

/**
 * Imperative controls for `@animate`, for orchestrating several elements.
 * (Motion for React's `useAnimation`/`useAnimationControls`.)
 */
export function animationControls(): LegacyAnimationControls {
  const subscribers = new Set<VisualElement>();

  const setVariants = (visualElement: VisualElement, labels: string[]) => {
    for (const key of [...labels].reverse()) {
      const variant = visualElement.getVariant(key);
      if (variant) setTarget(visualElement, variant as never);
      visualElement.variantChildren?.forEach((child) =>
        setVariants(child, labels),
      );
    }
  };

  const controls: LegacyAnimationControls = {
    subscribe(visualElement: VisualElement) {
      subscribers.add(visualElement);
      return () => void subscribers.delete(visualElement);
    },
    start(definition, transitionOverride) {
      const animations: Promise<unknown>[] = [];
      subscribers.forEach((visualElement) => {
        animations.push(
          animateVisualElement(visualElement, definition, {
            transitionOverride,
          }),
        );
      });
      return Promise.all(animations);
    },
    set(definition) {
      subscribers.forEach((visualElement) => {
        if (Array.isArray(definition)) setVariants(visualElement, definition);
        else if (typeof definition === 'string')
          setVariants(visualElement, [definition]);
        else setTarget(visualElement, definition as never);
      });
    },
    stop() {
      subscribers.forEach((visualElement) =>
        visualElement.values.forEach((value) => value.stop()),
      );
    },
    mount() {
      return () => controls.stop();
    },
  };

  return controls;
}

export function useAnimationControls(owner: Owner): LegacyAnimationControls {
  const controls = animationControls();
  const unmount = controls.mount();
  registerDestructor(owner, unmount);
  return controls;
}

export const useAnimation = useAnimationControls;

/* -------------------------------------------------------------------- */
/* Drag                                                                 */
/* -------------------------------------------------------------------- */

/**
 * Start dragging an element from another element's pointer event:
 *
 * ```gjs
 * dragControls = new DragControls();
 * <div {{on "pointerdown" this.startDrag}}></div>
 * <motion.div @drag="x" @dragControls={{this.dragControls}} />
 * ```
 */
export class DragControls {
  private componentControls = new Set<VisualElementDragControls>();

  subscribe(controls: VisualElementDragControls): () => void {
    this.componentControls.add(controls);
    return () => this.componentControls.delete(controls);
  }

  start(event: PointerEvent, options?: DragControlOptions) {
    this.componentControls.forEach((controls) =>
      controls.start(event, options),
    );
  }

  cancel() {
    this.componentControls.forEach((controls) => controls.cancel());
  }

  stop() {
    this.componentControls.forEach((controls) => controls.stop());
  }
}

export function useDragControls() {
  return new DragControls();
}

/* -------------------------------------------------------------------- */
/* Accessibility and state                                              */
/* -------------------------------------------------------------------- */

function prefersReducedMotionNow(): boolean {
  if (!hasReducedMotionListener.current) initPrefersReducedMotion();
  return Boolean(prefersReducedMotion.current);
}

class ReducedMotionState {
  @tracked current = prefersReducedMotionNow();
}

/**
 * Whether the device is set to reduce motion, as tracked state that
 * updates when the setting changes.
 */
export function useReducedMotion(owner?: Owner) {
  const state = new ReducedMotionState();
  if (typeof window !== 'undefined' && window.matchMedia) {
    const query = window.matchMedia('(prefers-reduced-motion)');
    const listener = () => (state.current = query.matches);
    query.addEventListener('change', listener);
    if (owner) {
      registerDestructor(owner, () =>
        query.removeEventListener('change', listener),
      );
    }
  }
  return state;
}

class CycleState<T> {
  @tracked index = 0;
  items: T[];
  constructor(items: T[]) {
    this.items = items;
  }
  get current(): T {
    return this.items[this.index]!;
  }
  /** Move to the next item, or jump to `index`. */
  cycle = (next?: number) => {
    this.index =
      typeof next === 'number'
        ? next
        : wrap(0, this.items.length, this.index + 1);
  };
}

/**
 * Cycle through a list of states, like animation variants.
 *
 * ```js
 * x = useCycle(0, 50, 100);
 * // this.x.current, this.x.cycle()
 * ```
 */
export function useCycle<T>(...items: T[]) {
  return new CycleState(items);
}

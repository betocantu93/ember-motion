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
  springValue,
  transformValue,
  type AnimationDefinition,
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
      return { ref } as RefBucket;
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

type RefLike<E extends Element = Element> = MotionRef<E> | { current: E | null };

/**
 * Wait until every given ref has an element, then run `start`. Its cleanup
 * runs when a ref changes (and it starts again) or the owner is destroyed.
 */
function whenRefsReady(
  owner: Owner,
  refs: (RefLike | undefined)[],
  start: () => (() => void) | void,
) {
  let cleanup: (() => void) | void;
  let isDestroyed = false;

  const restart = () => {
    cleanup?.();
    cleanup = undefined;
    if (isDestroyed) return;
    if (refs.some((ref) => ref && !ref.current)) return;
    cleanup = start();
  };

  const unsubscribes = refs.map((ref) =>
    ref instanceof MotionRef ? ref.onChange(() => schedule('afterRender', restart)) : undefined,
  );

  // Elements are attached as the owner renders.
  schedule('afterRender', restart);

  registerDestructor(owner, () => {
    isDestroyed = true;
    cleanup?.();
    unsubscribes.forEach((u) => u?.());
  });
}

/* -------------------------------------------------------------------- */
/* Motion values                                                        */
/* -------------------------------------------------------------------- */

/**
 * Create a motion value. Pass an owner to destroy it with the owner.
 */
export function useMotionValue<T>(initial: T, owner?: Owner): MotionValue<T> {
  const value = motionValue(initial);
  owner && registerDestructor(owner, () => value.destroy());
  return value;
}

type Transformer<I, O> = (input: I) => O;

/**
 * Create a motion value that transforms the output of others.
 *
 * - `useTransform(x, [0, 100], [0, 1])` maps from one range to another.
 * - `useTransform(x, (latest) => latest * 2)` transforms with a function.
 * - `useTransform([x, y], ([x, y]) => x + y)` combines several values.
 * - `useTransform(() => x.get() * 2)` derives from any motion values read.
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
export function useTransform<O>(
  value: MotionValue<number>,
  inputRange: number[],
  outputRange: O[],
  options?: TransformOptions<O>,
): MotionValue<O>;
export function useTransform(
  input: unknown,
  inputRangeOrTransformer?: unknown,
  outputRange?: unknown[],
  options?: TransformOptions<unknown>,
): MotionValue<unknown> {
  if (typeof input === 'function') {
    return transformValue(input as () => unknown);
  }
  if (typeof inputRangeOrTransformer === 'function') {
    const transformer = inputRangeOrTransformer as (v: unknown) => unknown;
    if (Array.isArray(input)) {
      const values = input as MotionValue[];
      return transformValue(() => transformer(values.map((v) => v.get())));
    }
    const value = input as MotionValue;
    return transformValue(() => transformer(value.get()));
  }
  return mapValue(
    input as MotionValue<number>,
    inputRangeOrTransformer as number[],
    outputRange as never,
    options as never,
  ) as MotionValue<unknown>;
}

/**
 * A motion value that animates to its target with a spring. Pass a number
 * to create one, or a motion value to follow.
 */
export function useSpring<T extends number | string>(
  source: T | MotionValue<T>,
  options?: SpringOptions,
): MotionValue<T> {
  return springValue(source as never, options) as unknown as MotionValue<T>;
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
        output += typeof value === 'object' && 'get' in value ? value.get() : value;
      }
    }
    return output;
  });
}

/**
 * A motion value that tracks another's velocity.
 */
export function useVelocity(value: MotionValue<number>, owner?: Owner): MotionValue<number> {
  const velocity = motionValue(value.getVelocity());
  const updateVelocity = () => {
    const latest = value.getVelocity();
    velocity.set(latest);
    if (latest) frame.update(updateVelocity);
  };
  const unsubscribe = value.on('change', () => {
    frame.update(updateVelocity, false, true);
  });
  owner &&
    registerDestructor(owner, () => {
      unsubscribe();
      cancelFrame(updateVelocity);
    });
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
export function useMotionValueEvent<V, E extends keyof MotionValueEventCallbacks<V>>(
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
  offset?: unknown[];
  axis?: 'x' | 'y';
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
    scrollXLength: motionValue(0),
    scrollYLength: motionValue(0),
  };
  const { container, target, ...rest } = options;

  whenRefsReady(owner, [container, target], () =>
    scroll(
      (
        _progress: number,
        { x, y }: { x: { current: number; progress: number; scrollLength: number }; y: { current: number; progress: number; scrollLength: number } },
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
export function useInView(owner: Owner, ref: RefLike, options: UseInViewOptions = {}) {
  const { root, margin, amount, once = false, initial = false } = options;
  const state = new InViewState(initial);

  whenRefsReady(owner, [ref, root], () => {
    if (once && state.isInView) return;
    state.isInView = initial;
    return inView(
      ref.current!,
      () => {
        state.isInView = true;
        return once
          ? undefined
          : () => {
              state.isInView = false;
            };
      },
      {
        root: root?.current ?? undefined,
        margin: margin as never,
        amount,
      },
    );
  });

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
 *   [scope, animate] = useAnimate(this);
 *   go = () => this.animate('li', { opacity: 1 });
 *   <template><ul {{this.scope}}>...</ul></template>
 * }
 * ```
 */
export function useAnimate<E extends Element = HTMLElement>(owner: Owner) {
  const scope = createRef<E>();
  const reduceMotion = prefersReducedMotionNow();
  const animate = createScopedAnimate({
    scope: scope as never,
    reduceMotion: reduceMotion || undefined,
  } as never);
  registerDestructor(owner, () => {
    scope.animations.forEach((animation) => animation.stop());
    scope.animations.length = 0;
  });
  return [scope, animate] as const;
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
      variant && setTarget(visualElement, variant as never);
      visualElement.variantChildren?.forEach((child) => setVariants(child, labels));
    }
  };

  const controls: LegacyAnimationControls = {
    subscribe(visualElement) {
      subscribers.add(visualElement);
      return () => void subscribers.delete(visualElement);
    },
    start(definition, transitionOverride) {
      const animations: Promise<unknown>[] = [];
      subscribers.forEach((visualElement) => {
        animations.push(
          animateVisualElement(visualElement, definition as AnimationDefinition, {
            transitionOverride,
          }),
        );
      });
      return Promise.all(animations);
    },
    set(definition) {
      subscribers.forEach((visualElement) => {
        if (Array.isArray(definition)) setVariants(visualElement, definition);
        else if (typeof definition === 'string') setVariants(visualElement, [definition]);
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
    this.componentControls.forEach((controls) => controls.start(event, options));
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
    owner && registerDestructor(owner, () => query.removeEventListener('change', listener));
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
    this.index = typeof next === 'number' ? next : wrap(0, this.items.length, this.index + 1);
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

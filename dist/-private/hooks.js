import { registerDestructor } from '@ember/destroyable';
import { schedule } from '@ember/runloop';
import { tracked } from '@glimmer/tracking';
import { setModifierManager, capabilities } from '@ember/modifier';
import { hasReducedMotionListener, initPrefersReducedMotion, prefersReducedMotion, frame, cancelFrame, transformValue, motionValue, mapValue, setTarget, animateVisualElement, isMotionValue, supportsViewTimeline, supportsScrollTimeline, bindAccelerate, microtask, cancelMicrotask, attachSpring, attachFollow, scopeMotion } from 'motion-dom';
import { createScopedAnimate, scroll, inView } from 'motion';
import { wrap } from 'motion-utils';
import { hasViewTimelineRange } from './scroll-range.js';
import { findBlock } from './context.js';
import { g, i } from 'decorator-transforms/runtime-esm';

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
class MotionRef {
  current = null;
  /** Running animations started by `useAnimate`'s scoped `animate`. */
  animations = [];
  listeners;
  constructor() {
    // `current` is an own property, which Motion checks for refs.
    this.current = null;
  }

  /** Called whenever the element is attached or detached. */
  onChange(listener) {
    (this.listeners ||= new Set()).add(listener);
    return () => this.listeners?.delete(listener);
  }

  /** @internal */
  set(element) {
    this.current = element;
    this.listeners?.forEach(listener => listener(element));
  }
}
setModifierManager(() => ({
  capabilities: capabilities('3.22'),
  createModifier(ref) {
    return {
      ref
    };
  },
  installModifier(bucket, element) {
    bucket.element = element;
    bucket.ref.set(element);
  },
  updateModifier() {},
  destroyModifier(bucket) {
    if (bucket.ref.current === bucket.element) bucket.ref.set(null);
  }
}), MotionRef.prototype);

/**
 * A `MotionRef`, typed so Glint accepts it in modifier position.
 */

function createRef() {
  return new MotionRef();
}
/**
 * Wait until every given ref has an element, then run `start`. Its cleanup
 * runs when a ref changes (and it starts again) or the owner is destroyed.
 */
function whenRefsReady(owner, refs, start, /** Runs on every restart, even while a ref is still empty. */
onRestart) {
  let cleanup;
  let isDestroyed = false;
  const restart = () => {
    cleanup?.();
    cleanup = undefined;
    if (isDestroyed) return;
    onRestart?.();
    if (refs.some(ref => ref && !ref.current)) return;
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
  const unsubscribes = refs.map(ref => ref instanceof MotionRef ? ref.onChange(scheduleRestart) : undefined);

  // Elements are attached as the owner renders.
  scheduleRestart();
  registerDestructor(owner, () => {
    isDestroyed = true;
    cleanup?.();
    unsubscribes.forEach(u => u?.());
  });
  return restart;
}

/* -------------------------------------------------------------------- */
/* Motion values                                                        */
/* -------------------------------------------------------------------- */

/**
 * Create a motion value. Pass an owner to destroy it with the owner.
 */
function useMotionValue(initial, owner) {
  const value = motionValue(initial);
  if (owner) registerDestructor(owner, () => value.destroy());
  return value;
}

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

function useTransform(input, inputRangeOrTransformer, outputRangeOrMap, options) {
  if (typeof input === 'function') {
    return transformValue(input);
  }
  if (typeof inputRangeOrTransformer === 'function') {
    const transformer = inputRangeOrTransformer;
    if (Array.isArray(input)) {
      const values = input;
      return transformValue(() => transformer(values.map(v => v.get())));
    }
    const value = input;
    return transformValue(() => transformer(value.get()));
  }
  const inputRange = inputRangeOrTransformer;

  // An output map: one motion value per key (framer-motion's useMapTransform).
  if (outputRangeOrMap && !Array.isArray(outputRangeOrMap)) {
    const output = {};
    for (const key of Object.keys(outputRangeOrMap)) {
      output[key] = useTransform(input, inputRange, outputRangeOrMap[key], options);
    }
    return output;
  }
  const outputRange = outputRangeOrMap;
  const result = mapValue(input, inputRange, outputRange, options);

  /**
   * Propagate a hardware-accelerated input (e.g. scroll progress from
   * `useScroll`) through range transforms, as framer-motion does.
   * WAAPI fills missing 0 and 1 offsets with the underlying value, so hold
   * the end values to match the clamped transform.
   */
  const inputAccelerate = input.accelerate;
  if (inputAccelerate && !inputAccelerate.isTransformed && options?.clamp !== false &&
  // WAAPI can't call a mixer
  !options?.mixer) {
    const ease = options?.ease;
    result.accelerate = {
      ...inputAccelerate,
      times: [0, ...inputRange, 1],
      keyframes: [outputRange[0], ...outputRange, outputRange[outputRange.length - 1]],
      isTransformed: true,
      ...(ease ? {
        ease: Array.isArray(ease) ? [ease[0], ...ease] : ease
      } : {})
    };
  }
  return result;
}

/**
 * A motion value that animates to its target with a spring. Pass a number
 * to create one, or a motion value to follow. Pass an owner to stop
 * following the source when the owner is destroyed.
 */

// Overloads keep `useSpring(0)` a MotionValue<number>, not MotionValue<0>.

function useSpring(source, options, owner) {
  return useFollow(source, options ?? {}, attachSpring, owner);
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

function useFollowValue(source, options, owner) {
  return useFollow(source, options ?? {}, attachFollow, owner);
}
function useFollow(source, options, attach, owner) {
  const value = motionValue(isMotionValue(source) ? source.get() : source);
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
function useMotionTemplate(fragments, ...values) {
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
function useVelocity(value, owner) {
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
function useTime(owner) {
  const time = motionValue(0);
  useAnimationFrame(owner, t => time.set(t));
  return time;
}

/**
 * Subscribe to a motion value's events until the owner is destroyed.
 */
function useMotionValueEvent(owner, value, event, callback) {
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
function trackedValue(owner, value) {
  const state = new TrackedValue(value.get());
  useMotionValueEvent(owner, value, 'change', latest => {
    state.current = latest;
  });
  return state;
}
class TrackedValue {
  static {
    g(this.prototype, "current", [tracked]);
  }
  #current = (i(this, "current"), void 0);
  constructor(initial) {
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
function useAnimationFrame(owner, callback) {
  let initialTimestamp = 0;
  const provideTimeSinceStart = ({
    timestamp,
    delta
  }) => {
    if (!initialTimestamp) initialTimestamp = timestamp;
    callback(timestamp - initialTimestamp, delta);
  };
  frame.update(provideTimeSinceStart, true);
  registerDestructor(owner, () => cancelFrame(provideTimeSinceStart));
}

/* -------------------------------------------------------------------- */
/* Scroll and viewport                                                  */
/* -------------------------------------------------------------------- */

const isRefPending = ref => Boolean(ref && !ref.current);
const isWebKit = () => typeof navigator !== 'undefined' && navigator.vendor === 'Apple Computer, Inc.';

/**
 * Where native ScrollTimeline/ViewTimeline is available, scroll progress
 * values carry an `accelerate` config, so motion elements (and range
 * `useTransform`s of them) animate on the compositor. Ported from
 * framer-motion's `useScroll`.
 */
function canAccelerateScroll(target, offset) {
  if (typeof window === 'undefined') return false;
  // WebKit's scroll timelines are new (Safari 26) and left these
  // animations unstyled there, so Safari, and every iOS browser, tracks
  // scroll from JS like browsers without them.
  if (isWebKit()) return false;
  return target ? supportsViewTimeline() && hasViewTimelineRange(offset) : supportsScrollTimeline() && !offset;
}
function makeAccelerateConfig(axis, options, container, target) {
  return {
    bind: bindAccelerate,
    factory: animation => {
      let cleanup;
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
          target: target?.current || undefined
        };
        try {
          cleanup = scroll(animation, scrollOptions);
        } catch {
          // A browser that refuses the native timeline still gets the
          // value: an explicit offset makes scroll() track it from JS.
          cleanup = scroll(animation, {
            ...scrollOptions,
            offset: scrollOptions.offset ?? [[0, 0], [1, 1]]
          });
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
    ease: v => v,
    duration: 1
  };
}

/**
 * Motion values for scroll position and progress.
 */
function useScroll(owner, options = {}) {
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
    scrollYLength: motionValue(0)
  };
  const {
    container,
    target,
    ...rest
  } = options;
  if (canAccelerateScroll(target, rest.offset)) {
    values.scrollXProgress.accelerate = makeAccelerateConfig('x', rest, container, target);
    values.scrollYProgress.accelerate = makeAccelerateConfig('y', rest, container, target);
  }
  whenRefsReady(owner, [container, target], () => scroll((_progress, {
    x,
    y
  }) => {
    values.scrollX.set(x.current);
    values.scrollXProgress.set(x.progress);
    values.scrollXLength.set(x.scrollLength);
    values.scrollY.set(y.current);
    values.scrollYProgress.set(y.progress);
    values.scrollYLength.set(y.scrollLength);
  }, {
    ...rest,
    container: container?.current ?? undefined,
    target: target?.current ?? undefined
  }));
  return values;
}
class InViewState {
  static {
    g(this.prototype, "isInView", [tracked]);
  }
  #isInView = (i(this, "isInView"), void 0);
  constructor(initial) {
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
function useInView(owner, ref, options = {}) {
  const {
    root,
    margin,
    amount,
    once = false,
    initial = false
  } = options;
  const state = new InViewState(initial);
  // Only write when the value changes, so templates don't re-render.
  const setInView = isInView => {
    if (state.isInView !== isInView) state.isInView = isInView;
  };
  // The element last observed (`undefined` before the first check).
  let observed;
  whenRefsReady(owner, [ref, root], () => {
    if (once && state.isInView) return;
    return inView(ref.current, () => {
      setInView(true);
      return once ? undefined : () => setInView(false);
    }, {
      root: root?.current ?? undefined,
      margin: margin,
      amount
    });
  }, () => {
    // Like framer-motion: when the observed element is removed or
    // swapped for another, it's no longer known to be in view.
    if (observed !== undefined && ref.current !== observed && !once) setInView(false);
    observed = ref.current;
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
 *   animation = useAnimate(this);
 *   scope = this.animation[0];
 *   go = () => this.animation[1]('li', { opacity: 1 });
 *   <template><ul {{this.scope}}>...</ul></template>
 * }
 * ```
 */
function useAnimate(owner) {
  const scope = createRef();
  const scopedAnimate = createScopedAnimate({
    scope: scope
  });
  /**
   * React reads `<MotionConfig>`'s `reducedMotion` and `skipAnimations`
   * from context when the hook runs. Here the scope element finds its
   * `<MotionConfig>` through the DOM, so read it when animating.
   */
  const animate = (...args) => {
    const config = scope.current ? findBlock(scope.current, 'config')?.value : undefined;
    // As in React, motion isn't reduced unless a `<MotionConfig>` asks.
    const mode = config?.reducedMotion ?? 'never';
    const reduceMotion = mode === 'always' ? true : mode === 'never' ? false : prefersReducedMotionNow() || undefined;
    const skipAnimations = config?.skipAnimations;
    if (reduceMotion === undefined && skipAnimations === undefined) {
      return scopedAnimate(...args);
    }
    // Read by timelines created with this scope.
    Object.assign(scope, {
      reduceMotion,
      skipAnimations
    });
    const configured = createScopedAnimate({
      scope: scope,
      reduceMotion,
      skipAnimations
    });
    return configured(...args);
  };
  registerDestructor(owner, () => {
    scope.animations.forEach(animation => animation.stop());
    scope.animations.length = 0;
  });
  return [scope, animate];
}
class ScopeMotionState {
  static {
    g(this.prototype, "current", [tracked], function () {
      return null;
    });
  }
  #current = (i(this, "current"), void 0);
  /** The active scope, for `run()` and `bind()` in event handlers. */
  /** @internal */
  restartScope;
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
function useScopeMotion(owner, ref, setup, options) {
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
function animationControls() {
  const subscribers = new Set();
  const setVariants = (visualElement, labels) => {
    for (const key of [...labels].reverse()) {
      const variant = visualElement.getVariant(key);
      if (variant) setTarget(visualElement, variant);
      visualElement.variantChildren?.forEach(child => setVariants(child, labels));
    }
  };
  const controls = {
    subscribe(visualElement) {
      subscribers.add(visualElement);
      return () => void subscribers.delete(visualElement);
    },
    start(definition, transitionOverride) {
      const animations = [];
      subscribers.forEach(visualElement => {
        animations.push(animateVisualElement(visualElement, definition, {
          transitionOverride
        }));
      });
      return Promise.all(animations);
    },
    set(definition) {
      subscribers.forEach(visualElement => {
        if (Array.isArray(definition)) setVariants(visualElement, definition);else if (typeof definition === 'string') setVariants(visualElement, [definition]);else setTarget(visualElement, definition);
      });
    },
    stop() {
      subscribers.forEach(visualElement => visualElement.values.forEach(value => value.stop()));
    },
    mount() {
      return () => controls.stop();
    }
  };
  return controls;
}
function useAnimationControls(owner) {
  const controls = animationControls();
  const unmount = controls.mount();
  registerDestructor(owner, unmount);
  return controls;
}
const useAnimation = useAnimationControls;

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
class DragControls {
  componentControls = new Set();
  subscribe(controls) {
    this.componentControls.add(controls);
    return () => this.componentControls.delete(controls);
  }
  start(event, options) {
    this.componentControls.forEach(controls => controls.start(event, options));
  }
  cancel() {
    this.componentControls.forEach(controls => controls.cancel());
  }
  stop() {
    this.componentControls.forEach(controls => controls.stop());
  }
}
function useDragControls() {
  return new DragControls();
}

/* -------------------------------------------------------------------- */
/* Accessibility and state                                              */
/* -------------------------------------------------------------------- */

function prefersReducedMotionNow() {
  if (!hasReducedMotionListener.current) initPrefersReducedMotion();
  return Boolean(prefersReducedMotion.current);
}
class ReducedMotionState {
  static {
    g(this.prototype, "current", [tracked], function () {
      return prefersReducedMotionNow();
    });
  }
  #current = (i(this, "current"), void 0);
}

/**
 * Whether the device is set to reduce motion, as tracked state that
 * updates when the setting changes.
 */
function useReducedMotion(owner) {
  const state = new ReducedMotionState();
  if (typeof window !== 'undefined' && window.matchMedia) {
    const query = window.matchMedia('(prefers-reduced-motion)');
    const listener = () => state.current = query.matches;
    query.addEventListener('change', listener);
    if (owner) {
      registerDestructor(owner, () => query.removeEventListener('change', listener));
    }
  }
  return state;
}
class CycleState {
  static {
    g(this.prototype, "index", [tracked], function () {
      return 0;
    });
  }
  #index = (i(this, "index"), void 0);
  items;
  constructor(items) {
    this.items = items;
  }
  get current() {
    return this.items[this.index];
  }
  /** Move to the next item, or jump to `index`. */
  cycle = next => {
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
function useCycle(...items) {
  return new CycleState(items);
}

export { DragControls, InViewState, MotionRef, ScopeMotionState, animationControls, createRef, trackedValue, useAnimate, useAnimation, useAnimationControls, useAnimationFrame, useCycle, useDragControls, useFollowValue, useInView, useMotionTemplate, useMotionValue, useMotionValueEvent, useReducedMotion, useScopeMotion, useScroll, useSpring, useTime, useTransform, useVelocity };
//# sourceMappingURL=hooks.js.map

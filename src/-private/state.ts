import {
  HTMLProjectionNode,
  HTMLVisualElement,
  SVGVisualElement,
  isAnimationControls,
  isControllingVariants,
  isForcedMotionValue,
  isMotionValue,
  isVariantLabel,
  isVariantNode,
  rootProjectionNode,
  resolveMotionValue,
  resolveVariantFromProps,
  scrapeHTMLMotionValuesFromProps,
  scrapeSVGMotionValuesFromProps,
  type IProjectionNode,
  type PresenceContextProps,
  type ResolvedValues,
  type VisualElement,
} from 'motion-dom';
import { findBlock, findBlocks, type ContextBlock } from './context.ts';
import { initFeatures } from './features/index.ts';
import { requestFlush, setFlushHandler } from './scheduler.ts';
import { layoutTracker } from './layout.ts';
import type { MotionProps } from './types.ts';
import type { Presence, PresenceChild } from './presence.ts';
import { mergeConfigs, type MotionConfigValue } from './config.ts';
import type { LayoutGroupValue } from './layout-group.ts';

/**
 * The motion state of every mounted element.
 */
export const stateByElement = new WeakMap<Element, MotionState>();

const pendingMounts: MotionState[] = [];
const pendingUpdates = new Set<MotionState>();

/**
 * Props that are passed to the VisualElement but never written to the DOM.
 */
type Props = MotionProps & Record<string, unknown>;

function isPlainObject(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== 'object') return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

/**
 * Glimmer's `(hash)` and `(array)` read their values lazily. Copy them into
 * plain objects, which consumes every tracked value they hold (so the
 * modifier updates when any of them change), and gives Motion fresh
 * objects to compare against the previous render's.
 */
export function snapshotValue(value: unknown, depth = 0): unknown {
  if (depth > 6) return value;
  if (Array.isArray(value))
    return value.map((v) => snapshotValue(v, depth + 1));
  if (isPlainObject(value)) {
    const copy: Record<string, unknown> = {};
    for (const key of Object.keys(value)) {
      copy[key] = snapshotValue(value[key], depth + 1);
    }
    return copy;
  }
  return value;
}

/**
 * Whether `next` has a motion value (in `style` or at the top level) that
 * `prev` doesn't have under the same key.
 */
function hasNewMotionValues(prev: Props | undefined, next: Props) {
  const changed = (
    a: Record<string, unknown> = {},
    b: Record<string, unknown> = {},
  ) => {
    for (const key in b) {
      if (isMotionValue(b[key]) && b[key] !== a[key]) return true;
    }
    return false;
  };
  return (
    changed(
      prev?.style as Record<string, unknown>,
      next.style as Record<string, unknown>,
    ) || changed(prev, next)
  );
}

function depthOf(node: Node) {
  let depth = 0;
  let current: Node | null = node;
  while ((current = current.parentNode)) depth++;
  return depth;
}

function findParentState(element: Element): MotionState | undefined {
  let current = element.parentElement;
  while (current) {
    const state = stateByElement.get(current);
    if (state && !state.isDestroyed) return state;
    current = current.parentElement;
  }
  return undefined;
}

interface TreeVariants {
  initial?: unknown;
  animate?: unknown;
}

let featuresReady = false;

export class MotionState {
  element: HTMLElement | SVGElement;
  props: Props;
  /** The props as passed in, before config and aliases are merged. */
  rawProps: Props;
  /** The live (lazily read) args, for reads before Glimmer re-renders. */
  liveArgs?: Record<string, unknown>;
  parent?: MotionState;
  /** Motion states whose closest motion ancestor is this one. */
  childStates = new Set<MotionState>();
  /**
   * The variant labels children inherited at the last create/update, to
   * tell when they change.
   */
  treeKey = '';
  visualElement?: VisualElement<HTMLElement | SVGElement>;
  presence?: Presence;
  presenceChild?: PresenceChild;
  presenceContext: PresenceContextProps | null = null;
  config: MotionConfigValue = {};
  private configBlocks: ContextBlock<'config', MotionConfigValue>[] = [];
  layoutGroup?: LayoutGroupValue;
  isCreated = false;
  /** Mounted taking over an existing layoutId lead (see create()). */
  private isLayoutTakeover = false;
  isMounted = false;
  isDestroyed = false;
  /** Waiting for `<AnimatePresence mode="wait">` to finish exiting. */
  isWaiting = false;
  /** The `@style` values last written to the element, by key. */
  private staticStyles = new Map<string, unknown>();
  /** Keys the VisualElement rendered on mount, which it owns from then on. */
  private mountedValueKeys = new Set<string>();
  private setAttributes = new Set<string>();

  constructor(element: HTMLElement | SVGElement, props: Props) {
    if (!featuresReady) {
      initFeatures();
      featuresReady = true;
    }
    this.element = element;
    this.rawProps = props;
    this.props = props;
    stateByElement.set(element, this);
    pendingMounts.push(this);
    requestFlush();
  }

  /* ------------------------------------------------------------------ */
  /* Context                                                            */
  /* ------------------------------------------------------------------ */

  /**
   * The variant labels this element's children inherit.
   */
  get treeVariants(): TreeVariants {
    const props = this.props;
    if (isControllingVariants(props as never)) {
      const { initial, animate } = props as {
        initial: unknown;
        animate: unknown;
      };
      return {
        initial:
          initial === false || isVariantLabel(initial) ? initial : undefined,
        animate: isVariantLabel(animate) ? animate : undefined,
      };
    }
    return props.inherit !== false ? (this.parent?.treeVariants ?? {}) : {};
  }

  private resolveContext() {
    const element = this.element;
    this.parent = findParentState(element);

    const configBlocks = findBlocks(element, 'config') as ContextBlock<
      'config',
      MotionConfigValue
    >[];
    this.configBlocks = configBlocks;
    this.config = mergeConfigs(configBlocks.map((block) => block.value));

    const layoutGroupBlock = findBlock<LayoutGroupValue>(
      element,
      'layoutGroup',
    );
    this.layoutGroup = layoutGroupBlock?.value;

    const presenceBlock = findBlock<Presence>(element, 'presence');
    const presence = presenceBlock?.value;
    if (presence) {
      const child = presence.childFor(element);
      if (child) {
        this.presence = presence;
        this.presenceChild = child;
        this.presenceContext = child.context;
        child.states.add(this);
      }
    }
  }

  /**
   * Merge config, aliases and the layout group's id into the props that
   * the VisualElement reads.
   */
  private buildProps(raw: Props): Props {
    const { config } = this;
    const props: Props = { ...raw };

    if (props.transition === undefined && config.transition) {
      props.transition = config.transition;
    }
    if (config.transformPagePoint && !props.transformPagePoint) {
      props.transformPagePoint = config.transformPagePoint;
    }
    if (props.whilePress !== undefined && props.whileTap === undefined) {
      (props as Record<string, unknown>).whileTap = props.whilePress;
    }
    if (props.onPressStart && !props.onTapStart)
      props.onTapStart = props.onPressStart;
    if (props.onPress && !props.onTap) props.onTap = props.onPress;
    if (props.onPressCancel && !props.onTapCancel)
      props.onTapCancel = props.onPressCancel;

    if (props.layoutId !== undefined && this.layoutGroup?.id) {
      props.layoutId = `${this.layoutGroup.id}-${props.layoutId as string}`;
    }
    if (this.isLayoutTakeover) props.initial = false;

    return props;
  }

  /* ------------------------------------------------------------------ */
  /* Lifecycle                                                          */
  /* ------------------------------------------------------------------ */

  /**
   * Phase 1, parents first: find context and create the VisualElement.
   */
  create() {
    if (this.isCreated || this.isDestroyed) return;
    this.isCreated = true;
    this.resolveContext();
    this.parent?.childStates.add(this);

    let props = this.buildProps(this.rawProps);
    /**
     * Port of framer-motion #2362: an element that mounts with the layoutId
     * of one that's already rendered takes over from it with a shared
     * layout animation, so it mounts as if initial={false} (only when it has
     * an initial, so removing its animate values still restores defaults).
     */
    if (
      props.layoutId !== undefined &&
      props.initial &&
      rootProjectionNode.current?.sharedNodes.get(props.layoutId as string)
        ?.lead
    ) {
      this.isLayoutTakeover = true;
      props = this.buildProps(this.rawProps);
    }
    this.props = props;
    this.treeKey = treeKeyOf(this.treeVariants);
    const parentElement = this.parent?.visualElement;

    const latestValues = this.makeLatestValues(props);
    this.mountedValueKeys = new Set(Object.keys(latestValues));
    const isSVG = this.element instanceof SVGElement;

    const options = {
      visualState: { latestValues, renderState: undefined as never },
      parent: parentElement,
      props: props as never,
      presenceContext: this.presenceContext,
      blockInitialAnimation: this.presenceContext
        ? this.presenceContext.initial === false
        : false,
      // React's default when no <MotionConfig> sets it.
      reducedMotionConfig: this.config.reducedMotion ?? 'never',
      skipAnimations: this.config.skipAnimations,
    };

    /**
     * The VisualElement constructor sets each motion value in props to its
     * latest value. React builds the VisualElement while rendering, before
     * effects can change those values; here it's built after the render, so
     * a value that already holds its latest value (e.g. a `useSpring` whose
     * source changed during render) mustn't be set again: setting a
     * following value retargets its animation. Hold those keys back.
     */
    const scrape = isSVG
      ? scrapeSVGMotionValuesFromProps
      : scrapeHTMLMotionValuesFromProps;
    const motionValues = scrape(props as never, {} as never) as Record<
      string,
      unknown
    >;
    const heldBack: ResolvedValues = {};
    for (const key in motionValues) {
      const value = motionValues[key];
      if (isMotionValue(value) && latestValues[key] === value.get()) {
        heldBack[key] = latestValues[key]!;
        delete latestValues[key];
      }
    }

    const visualElement = (isSVG
      ? new SVGVisualElement(options as never)
      : new HTMLVisualElement(
          options as never,
          {
            allowProjection: true,
          } as never,
        )) as unknown as VisualElement<HTMLElement | SVGElement>;

    Object.assign(visualElement.latestValues, heldBack);
    // The constructor also snapshots latestValues as the base values that
    // gestures and removed animation props return to.
    const ve = visualElement as unknown as {
      baseTarget: ResolvedValues;
      initialValues: ResolvedValues;
    };
    Object.assign(ve.baseTarget, heldBack);
    if (props.initial) {
      for (const key in heldBack)
        if (!(key in ve.initialValues)) ve.initialValues[key] = heldBack[key]!;
    }
    this.visualElement = visualElement;

    if (needsProjection(props)) {
      (
        HTMLProjectionNode as unknown as {
          create(ve: VisualElement, props: Props, config?: unknown): void;
        }
      ).create(
        visualElement as VisualElement,
        props,
        this.layoutGroup?.switchLayoutGroup,
      );
    }
  }

  /**
   * Phase 2, children first: attach to the element and write the first
   * styles, before the browser paints.
   */
  mount() {
    const { visualElement, element } = this;
    if (!visualElement || this.isMounted || this.isDestroyed) return;
    this.isMounted = true;

    this.applyAttributes();
    this.applyStaticStyles();

    visualElement.mount(element);
    visualElement.updateFeatures();
    visualElement.render();

    layoutTracker.attach(this);
  }

  /**
   * Phase 3, children first: start the animations to `animate`.
   */
  animateOnMount() {
    const { visualElement } = this;
    if (!visualElement || this.isDestroyed) return;
    visualElement.animationState?.animateChanges();
  }

  finishMount() {
    if (this.visualElement) this.visualElement.enteringChildren = undefined;
  }

  /**
   * New args from the modifier.
   */
  setProps(rawProps: Props) {
    const previous = this.rawProps;
    this.rawProps = rawProps;
    if (!this.isCreated) return;
    /**
     * Like framer-motion's `memo(arePropsEqual)`: args recomputed to equal
     * values (e.g. a `(hash)` whose inputs were set to the same values)
     * have nothing to update. Layout and drag elements always update, as
     * they measure on every render.
     */
    if (
      !rawProps.layout &&
      rawProps.layoutId === undefined &&
      !rawProps.drag &&
      isShallowEqual(previous, rawProps, isShallowEqual) &&
      isShallowEqual(
        this.config as Record<string, unknown>,
        mergeConfigs(this.configBlocks.map((block) => block.value)) as Record<
          string,
          unknown
        >,
        isShallowEqual,
      )
    ) {
      return;
    }
    pendingUpdates.add(this);
    requestFlush();
  }

  /**
   * Apply new props after Glimmer has re-rendered. Returns whether the
   * variant labels this element's children inherit changed.
   *
   * Like React's commit, every element's props are applied (parents first)
   * before any element diffs its animations (`animateUpdate`, children
   * first), so animation state reads its parent's latest props.
   */
  update(): boolean {
    const { visualElement } = this;
    if (!visualElement || !this.isMounted || this.isDestroyed) return false;

    // `<MotionConfig>` args may have changed (the modifier consumes them).
    this.config = mergeConfigs(this.configBlocks.map((block) => block.value));
    const prevProps = this.props;
    const props = (this.props = this.buildProps(this.rawProps));
    const previousTreeKey = this.treeKey;
    this.treeKey = treeKeyOf(this.treeVariants);

    if (!visualElement.projection && needsProjection(props)) {
      (
        HTMLProjectionNode as unknown as {
          create(ve: VisualElement, props: Props, config?: unknown): void;
        }
      ).create(
        visualElement as VisualElement,
        props,
        this.layoutGroup?.switchLayoutGroup,
      );
    }

    visualElement.update(props as never, this.presenceContext);
    /**
     * motion-dom leaves rendering a newly bound motion value to the
     * framework (React writes it as it re-renders the style prop), so when
     * `@style` swaps in a different motion value, write it now rather than
     * waiting for the value to change.
     */
    if (hasNewMotionValues(prevProps, props)) visualElement.render();
    this.applyAttributes();
    this.applyStaticStyles();
    visualElement.updateFeatures();
    // As framer-motion's layout effect does after every render, so values
    // set from props (e.g. `@style` transforms) are written this microtask.
    visualElement.scheduleRenderMicrotask();
    layoutTracker.update(this);
    return this.treeKey !== previousTreeKey;
  }

  /**
   * Diff the animation props applied by `update()` and start animations.
   */
  animateUpdate() {
    const { visualElement } = this;
    if (!visualElement || !this.isMounted || this.isDestroyed) return;
    visualElement.animationState?.animateChanges();
  }

  /**
   * Called with a new presence context while exiting or re-entering.
   */
  setPresenceContext(context: PresenceContextProps) {
    this.presenceContext = context;
    const { visualElement } = this;
    if (!visualElement || !this.isMounted) return;
    visualElement.update(this.props as never, context);
    visualElement.updateFeatures();
  }

  /**
   * The modifier was torn down. Inside `<AnimatePresence>`, the element may
   * be kept around to animate out first.
   */
  willDestroy() {
    if (this.isDestroyed) return;

    const index = pendingMounts.indexOf(this);
    if (index !== -1) pendingMounts.splice(index, 1);
    pendingUpdates.delete(this);

    if (this.presence?.handleRemoval(this)) return;
    this.destroy();
  }

  /**
   * Unmount for good.
   */
  destroy() {
    if (this.isDestroyed) return;
    this.isDestroyed = true;
    this.parent?.childStates.delete(this);
    layoutTracker.detach(this);
    this.visualElement?.unmount();
    this.presenceChild?.states.delete(this);
    if (stateByElement.get(this.element) === this) {
      stateByElement.delete(this.element);
    }
  }

  /* ------------------------------------------------------------------ */
  /* Rendering                                                          */
  /* ------------------------------------------------------------------ */

  /**
   * Port of framer-motion's makeLatestValues: the values the element
   * renders with on mount.
   */
  private makeLatestValues(props: Props): ResolvedValues {
    const values: ResolvedValues = {};
    const scrape =
      this.element instanceof SVGElement
        ? scrapeSVGMotionValuesFromProps
        : scrapeHTMLMotionValuesFromProps;
    const motionValues = scrape(props as never, {} as never) as Record<
      string,
      unknown
    >;

    for (const key in motionValues) {
      values[key] = resolveMotionValue(motionValues[key] as never) as never;
    }

    let { initial, animate } = props as { initial: unknown; animate: unknown };
    const controlling = isControllingVariants(props as never);
    const variantNode = isVariantNode(props as never);
    const context = this.parent?.treeVariants;

    if (context && variantNode && !controlling && props.inherit !== false) {
      if (initial === undefined) initial = context.initial;
      if (animate === undefined) animate = context.animate;
    }

    let isInitialAnimationBlocked = this.presenceContext
      ? this.presenceContext.initial === false
      : false;
    isInitialAnimationBlocked = isInitialAnimationBlocked || initial === false;

    /**
     * As in Motion for Vue: under `skipAnimations` an element starts where
     * its (skipped) animation ends, so it never draws `initial` for a frame.
     * Unlike `initial={false}`, the mount animation still runs (instantly).
     */
    const startsAtAnimate =
      !isInitialAnimationBlocked && Boolean(this.config.skipAnimations);
    const variantsToSet = isInitialAnimationBlocked
      ? [animate]
      : startsAtAnimate
        ? [initial, animate]
        : [initial];

    for (const variantToSet of variantsToSet) {
      if (
        !variantToSet ||
        typeof variantToSet === 'boolean' ||
        isAnimationControls(variantToSet)
      ) {
        continue;
      }
      const isFinal = isInitialAnimationBlocked || variantToSet === animate;
      const list = Array.isArray(variantToSet) ? variantToSet : [variantToSet];
      for (const definition of list) {
        const resolved = resolveVariantFromProps(
          props as never,
          definition as never,
        );
        if (!resolved) continue;
        const {
          transitionEnd,
          transition: _transition,
          ...target
        } = resolved as Record<string, unknown>;
        for (const key in target) {
          let valueTarget = target[key];
          if (Array.isArray(valueTarget)) {
            const i = isFinal ? valueTarget.length - 1 : 0;
            valueTarget = valueTarget[i];
          }
          if (valueTarget !== null) values[key] = valueTarget as never;
        }
        for (const key in transitionEnd as Record<string, unknown>) {
          values[key] = (transitionEnd as Record<string, unknown>)[
            key
          ] as never;
        }
      }
    }

    return values;
  }

  /**
   * `@style` values that aren't motion values or transforms are written
   * straight to the element, as React would render them.
   */
  private applyStaticStyles() {
    const element = this.element;
    const style = (this.props.style ?? {}) as Record<string, unknown>;
    const nextKeys = new Set<string>();

    /**
     * Like React's style diffing, only write values that changed since the
     * last render, so an unchanged `@style` doesn't overwrite what Motion
     * rendered since. Values Motion rendered on mount (from `initial`) or
     * has a motion value for are Motion's to render, as React merges
     * those over `style`.
     */
    const previous = this.staticStyles;
    const next = new Map<string, unknown>();
    for (const key in style) {
      const value = style[key];
      if (
        isMotionValue(value) ||
        isForcedMotionValue(key, this.props as never)
      ) {
        continue;
      }
      if (this.visualElement?.hasValue(key) || this.mountedValueKeys.has(key))
        continue;
      nextKeys.add(key);
      next.set(key, value);
      if (!previous.has(key) || previous.get(key) !== value) {
        setStyle(element, key, value);
      }
    }

    for (const key of previous.keys()) {
      if (!nextKeys.has(key)) setStyle(element, key, null);
    }
    this.staticStyles = next;

    const props = this.props;
    if (props.drag && props.dragListener !== false) {
      const s = element.style as CSSStyleDeclaration & Record<string, string>;
      s.userSelect = 'none';
      s.setProperty('-webkit-user-select', 'none');
      s.setProperty('-webkit-touch-callout', 'none');
      s.touchAction =
        props.drag === true ? 'none' : `pan-${props.drag === 'x' ? 'y' : 'x'}`;
    }
  }

  private applyAttributes() {
    const { element, props } = this;
    const wants = new Set<string>();

    if (props.drag && props.dragListener !== false) {
      wants.add('draggable');
      if (!element.hasAttribute('draggable')) {
        element.setAttribute('draggable', 'false');
        this.setAttributes.add('draggable');
      }
    }

    if (props.onTap || props.onTapStart || props.whileTap) {
      wants.add('tabindex');
      if (!element.hasAttribute('tabindex')) {
        element.setAttribute('tabindex', '0');
        this.setAttributes.add('tabindex');
      }
    }

    /**
     * `fx` marks the element for a canvas layer to draw. As in Motion for
     * React and Vue, `true` or `""` renders a bare `fx` attribute.
     */
    if (props.fx === true || (props.fx as unknown) === '') {
      wants.add('fx');
      if (!element.hasAttribute('fx')) {
        element.setAttribute('fx', '');
        this.setAttributes.add('fx');
      }
    }

    for (const name of this.setAttributes) {
      if (!wants.has(name)) {
        element.removeAttribute(name);
        this.setAttributes.delete(name);
      }
    }
  }

  get projection(): IProjectionNode | undefined {
    return this.visualElement?.projection as IProjectionNode | undefined;
  }
}

/**
 * Ported from framer-motion's `isShallowEqual` (MIT): compares plain objects
 * and arrays key by key with `isEqual`, anything else by identity.
 */
function isShallowEqual(
  a: unknown,
  b: unknown,
  isEqual: (a: unknown, b: unknown) => boolean = (x, y) => x === y,
): boolean {
  if (a === b) return true;
  const type = (a as { constructor?: unknown } | null | undefined)?.constructor;
  if (
    !b ||
    type !== (b as { constructor?: unknown }).constructor ||
    (type !== Object && type !== Array)
  ) {
    return false;
  }
  let numKeys = 0;
  for (const key in b as Record<string, unknown>) {
    numKeys++;
    if (
      !isEqual(
        (a as Record<string, unknown>)[key],
        (b as Record<string, unknown>)[key],
      )
    ) {
      return false;
    }
  }
  return numKeys === Object.keys(a as object).length;
}

function treeKeyOf({ initial, animate }: TreeVariants) {
  return JSON.stringify([initial, animate]);
}

function setStyle(
  element: HTMLElement | SVGElement,
  key: string,
  value: unknown,
) {
  const style = element.style;
  const isEmpty = value === null || value === undefined || value === false;
  if (key.startsWith('--')) {
    isEmpty ? style.removeProperty(key) : style.setProperty(key, String(value));
  } else {
    (style as unknown as Record<string, string>)[key] = isEmpty
      ? ''
      : typeof value === 'number' && !unitlessKeys.has(key)
        ? `${value}px`
        : String(value);
  }
}

const unitlessKeys = new Set([
  'opacity',
  'zIndex',
  'fontWeight',
  'lineHeight',
  'flex',
  'flexGrow',
  'flexShrink',
  'order',
  'zoom',
  'fillOpacity',
  'strokeOpacity',
  'strokeWidth',
  'scale',
  'aspectRatio',
  'gridRow',
  'gridColumn',
  'columnCount',
  'orphans',
  'widows',
]);

/* -------------------------------------------------------------------- */
/* Flush                                                                */
/* -------------------------------------------------------------------- */

const flush = () => {
  if (pendingMounts.length) {
    const batch = pendingMounts
      .splice(0)
      .filter((state) => !state.isDestroyed && state.element.isConnected)
      .map((state) => ({ state, depth: depthOf(state.element) }))
      .sort((a, b) => a.depth - b.depth)
      .map(({ state }) => state);

    const ready: MotionState[] = [];

    for (const state of batch) {
      state.create();
      if (state.presence?.shouldWait(state)) {
        state.isWaiting = true;
      } else {
        ready.push(state);
      }
    }

    mountStates(ready);
  }

  if (pendingUpdates.size) {
    const pending = [...pendingUpdates]
      .map((state) => ({ state, depth: depthOf(state.element) }))
      .sort((a, b) => a.depth - b.depth)
      .map(({ state }) => state);
    pendingUpdates.clear();

    /**
     * In React, every motion descendant re-renders when the variant labels
     * it inherits change (they're in MotionContext), even if its own props
     * didn't. Glimmer only updates elements whose own args changed, so
     * update the children of any element whose inherited labels changed
     * too: e.g. so a child animates a value its new variant no longer
     * defines back to its base.
     */
    const updated: MotionState[] = [];
    const seen = new Set<MotionState>();
    const applyProps = (state: MotionState) => {
      if (seen.has(state) || state.isWaiting) return;
      seen.add(state);
      updated.push(state);
      if (state.update()) state.childStates.forEach(applyProps);
    };
    pending.forEach(applyProps);

    // Children first, as React runs effects.
    for (let i = updated.length - 1; i >= 0; i--) updated[i]!.animateUpdate();
  }

  layoutTracker.afterRender();
};

/**
 * Mount freshly created states: children first, as React's effects run.
 */
export function mountStates(states: MotionState[]) {
  for (let i = states.length - 1; i >= 0; i--) states[i]!.mount();
  for (let i = states.length - 1; i >= 0; i--) states[i]!.animateOnMount();
  for (const state of states) state.finishMount();
}

setFlushHandler(flush);

/**
 * React gives every motion element a projection node; here only elements
 * that take part in layout animation get one, as they're measured on every
 * render.
 */
function needsProjection(props: Props) {
  return Boolean(
    props.layout ||
    props.layoutId !== undefined ||
    props.drag ||
    props.layoutScroll ||
    props.layoutRoot,
  );
}

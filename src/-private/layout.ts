/**
 * Drives projection nodes (layout animations, shared `layoutId` transitions
 * and drag measurement) from Ember's render cycle. Ported from
 * framer-motion's MeasureLayout (MIT, Copyright (c) 2018 Framer B.V.).
 */
import { globalProjectionState, type IProjectionNode } from 'motion-dom';
import { addBeforeRender, requestFlush } from './scheduler.ts';
import type { MotionState } from './state.ts';

type Props = Record<string, unknown>;

const layoutOptions = ({ layout, layoutDependency, layoutAnchor }: Props) => ({
  layout,
  layoutDependency,
  layoutAnchor,
  animationType: typeof layout === 'string' ? layout : 'both',
});

/**
 * A projection node that takes part in layout updates. Drag-only elements
 * have a node that only measures.
 */
function nodeOf(state: MotionState): IProjectionNode | undefined {
  const projection = state.projection;
  return projection &&
    !(projection as { isMeasureOnly?: boolean }).isMeasureOnly
    ? projection
    : undefined;
}

/**
 * Move a mounted node to its new layoutId's stack.
 */
function switchLayoutId(projection: IProjectionNode, layoutId?: string) {
  const { snapshot } = projection;
  const stack = projection.getStack();
  stack?.remove(projection);
  const lead = stack?.lead;
  if (stack?.prevLead === projection && lead!.resumeFrom === projection) {
    lead!.resumeFrom =
      lead!.currentAnimation =
      projection.resumingFrom =
        undefined;
  }
  projection.options.layoutId = layoutId;

  if (!layoutId) {
    (projection as { needsShow?: boolean }).needsShow = true;
    return;
  }
  projection.root!.registerSharedNode(layoutId, projection);

  return () => {
    const { resumeFrom } = projection;
    if (
      resumeFrom?.isPresent !== false &&
      projection.getStack()!.members.includes(resumeFrom!)
    ) {
      resumeFrom!.hide();
      projection.resumeFrom = undefined;
      projection.snapshot = snapshot;
    }
  };
}

class LayoutTracker {
  private states = new Set<MotionState>();
  private nodes = new WeakMap<MotionState, IProjectionNode>();
  private dependencies = new WeakMap<MotionState, unknown>();
  private layoutIds = new WeakMap<MotionState, unknown>();
  private takeOvers: VoidFunction[] = [];
  private hasTakenAnySnapshot = false;
  private needsDidUpdate = false;
  private removeHook?: () => void;

  attach(state: MotionState) {
    const projection = nodeOf(state);
    if (!projection) return;

    this.states.add(state);
    this.nodes.set(state, projection);
    this.removeHook ||= addBeforeRender(() => this.snapshot());

    globalProjectionState.hasEverUpdated = true;
    state.layoutGroup?.group?.add(projection);

    if (this.hasTakenAnySnapshot) this.needsDidUpdate = true;

    const { props } = state;
    if (projection.options.layoutId !== props.layoutId) {
      switchLayoutId(projection, props.layoutId as string | undefined)?.();
    }

    projection.addEventListener('animationComplete', () =>
      state.presenceChild?.checkComplete(),
    );
    projection.setOptions({
      ...layoutOptions(props),
      onExitComplete: () => state.presenceChild?.checkComplete(),
    } as never);

    this.dependencies.set(state, props.layoutDependency);
    this.layoutIds.set(state, props.layoutId);
    requestFlush();
  }

  update(state: MotionState) {
    const { props } = state;
    if (!props.layout && props.layoutId === undefined && !props.drag) {
      // No longer measured, as framer-motion's MeasureLayout unmounts.
      this.release(state);
      return;
    }
    if (!this.nodes.has(state)) {
      this.attach(state);
      return;
    }
    const projection = this.nodes.get(state)!;
    projection.setOptions(layoutOptions(state.props) as never);
  }

  /**
   * Stop driving an element's node (it keeps it, but leaves its group).
   */
  private release(state: MotionState) {
    const projection = this.nodes.get(state);
    if (!projection) return;
    state.layoutGroup?.group?.remove(projection);
    this.states.delete(state);
    this.nodes.delete(state);
    // It may have been snapshotted this render: finish that update.
    projection.root && this.releasedRoots.add(projection.root);
  }

  private releasedRoots = new Set<IProjectionNode>();

  detach(state: MotionState) {
    const projection = this.nodes.get(state);
    this.hasTakenAnySnapshot = true;
    if (!projection) return;
    projection.scheduleCheckAfterUnmount();
    state.layoutGroup?.group?.remove(projection);
    this.states.delete(state);
    this.nodes.delete(state);
    this.needsDidUpdate = true;
    requestFlush();
  }

  /**
   * Before Glimmer renders: snapshot the layout of every element that might
   * change, like React's getSnapshotBeforeUpdate.
   */
  private snapshot() {
    let didSnapshot = false;

    for (const state of this.states) {
      const projection = this.nodes.get(state);
      if (!projection || !state.isMounted || !state.element.isConnected)
        continue;

      const live = state.liveArgs;
      const layoutDependency = live
        ? live.layoutDependency
        : state.props.layoutDependency;
      const prevDependency = this.dependencies.get(state);
      this.dependencies.set(state, layoutDependency);

      const isPresent =
        !state.presenceChild || state.presenceChild.context.isPresent;
      projection.isPresent = isPresent;

      // A changed layoutId moves the node to another stack.
      let layoutId = live ? live.layoutId : state.props.layoutId;
      if (layoutId !== undefined && state.layoutGroup?.id) {
        layoutId = `${state.layoutGroup.id}-${layoutId as string}`;
      }
      if (layoutId !== this.layoutIds.get(state)) {
        this.layoutIds.set(state, layoutId);
        projection.willUpdate();
        const takeOver = switchLayoutId(
          projection,
          layoutId as string | undefined,
        );
        takeOver && this.takeOvers.push(takeOver);
        didSnapshot = true;
        continue;
      }

      if (
        state.props.drag ||
        layoutDependency === undefined ||
        layoutDependency !== prevDependency
      ) {
        projection.willUpdate();
        didSnapshot = true;
      }
    }

    if (didSnapshot) {
      this.hasTakenAnySnapshot = true;
      this.needsDidUpdate = true;
      requestFlush();
    }
  }

  /**
   * Snapshot a single element now, e.g. as it starts to exit.
   */
  willUpdate(state: MotionState) {
    const projection = this.nodes.get(state);
    if (!projection) return;
    projection.willUpdate();
    this.hasTakenAnySnapshot = true;
    this.needsDidUpdate = true;
    requestFlush();
  }

  /**
   * After Glimmer renders and new elements mount: measure and animate.
   */
  afterRender() {
    if (!this.needsDidUpdate) return;
    this.needsDidUpdate = false;

    for (const takeOver of this.takeOvers.splice(0)) takeOver();

    const roots = new Set<IProjectionNode>(this.releasedRoots);
    this.releasedRoots.clear();
    for (const state of this.states) {
      const root = this.nodes.get(state)?.root;
      root && roots.add(root);
    }
    for (const root of roots) root.didUpdate();
  }

  nodeFor(state: MotionState) {
    return this.nodes.get(state);
  }
}

export const layoutTracker = new LayoutTracker();

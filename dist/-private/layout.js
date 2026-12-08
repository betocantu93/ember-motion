import { globalProjectionState } from 'motion-dom';
import { addBeforeRender, requestFlush } from './scheduler.js';

/**
 * Drives projection nodes (layout animations, shared `layoutId` transitions
 * and drag measurement) from Ember's render cycle. Ported from
 * framer-motion's MeasureLayout (MIT, Copyright (c) 2018 Framer B.V.).
 */
const layoutOptions = ({
  layout,
  layoutDependency,
  layoutAnchor
}) => ({
  layout,
  layoutDependency,
  layoutAnchor,
  animationType: typeof layout === 'string' ? layout : 'both'
});

/**
 * A projection node that takes part in layout updates. Drag-only elements
 * have a node that only measures.
 */
function nodeOf(state) {
  const projection = state.projection;
  return projection && !projection.isMeasureOnly ? projection : undefined;
}

/**
 * Move a mounted node to its new layoutId's stack.
 */
function switchLayoutId(projection, layoutId) {
  const {
    snapshot
  } = projection;
  const stack = projection.getStack();
  stack?.remove(projection);
  const lead = stack?.lead;
  if (stack?.prevLead === projection && lead.resumeFrom === projection) {
    lead.resumeFrom = lead.currentAnimation = projection.resumingFrom = undefined;
  }
  projection.options.layoutId = layoutId;
  if (!layoutId) {
    projection.needsShow = true;
    return;
  }
  projection.root.registerSharedNode(layoutId, projection);
  return () => {
    const {
      resumeFrom
    } = projection;
    if (resumeFrom?.isPresent !== false && projection.getStack().members.includes(resumeFrom)) {
      resumeFrom.hide();
      projection.resumeFrom = undefined;
      projection.snapshot = snapshot;
    }
  };
}
class LayoutTracker {
  states = new Set();
  nodes = new WeakMap();
  dependencies = new WeakMap();
  layoutIds = new WeakMap();
  takeOvers = [];
  hasTakenAnySnapshot = false;
  needsDidUpdate = false;
  removeHook;
  attach(state) {
    const projection = nodeOf(state);
    if (!projection) return;
    this.states.add(state);
    this.nodes.set(state, projection);
    this.removeHook ||= addBeforeRender(() => this.snapshot());
    globalProjectionState.hasEverUpdated = true;
    state.layoutGroup?.group?.add(projection);
    if (this.hasTakenAnySnapshot) this.needsDidUpdate = true;
    const {
      props
    } = state;
    if (projection.options.layoutId !== props.layoutId) {
      switchLayoutId(projection, props.layoutId)?.();
    }
    projection.addEventListener('animationComplete', () => state.presenceChild?.checkComplete());
    projection.setOptions({
      ...layoutOptions(props),
      onExitComplete: () => state.presenceChild?.checkComplete()
    });
    this.dependencies.set(state, props.layoutDependency);
    this.layoutIds.set(state, props.layoutId);
    requestFlush();
  }
  update(state) {
    const {
      props
    } = state;
    if (!props.layout && props.layoutId === undefined && !props.drag) {
      // No longer measured, as framer-motion's MeasureLayout unmounts.
      this.release(state);
      return;
    }
    if (!this.nodes.has(state)) {
      this.attach(state);
      return;
    }
    const projection = this.nodes.get(state);
    projection.setOptions(layoutOptions(state.props));
  }

  /**
   * Stop driving an element's node (it keeps it, but leaves its group).
   */
  release(state) {
    const projection = this.nodes.get(state);
    if (!projection) return;
    state.layoutGroup?.group?.remove(projection);
    this.states.delete(state);
    this.nodes.delete(state);
    // It may have been snapshotted this render: finish that update.
    if (projection.root) this.releasedRoots.add(projection.root);
  }
  releasedRoots = new Set();
  detach(state) {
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
  snapshot() {
    let didSnapshot = false;
    for (const state of this.states) {
      const projection = this.nodes.get(state);
      if (!projection || !state.isMounted || !state.element.isConnected) continue;
      const live = state.liveArgs;
      const layoutDependency = live ? live.layoutDependency : state.props.layoutDependency;
      const prevDependency = this.dependencies.get(state);
      this.dependencies.set(state, layoutDependency);
      const isPresent = !state.presenceChild || state.presenceChild.context.isPresent;
      projection.isPresent = isPresent;

      // A changed layoutId moves the node to another stack.
      let layoutId = live ? live.layoutId : state.props.layoutId;
      if (layoutId !== undefined && state.layoutGroup?.id) {
        layoutId = `${state.layoutGroup.id}-${layoutId}`;
      }
      if (layoutId !== this.layoutIds.get(state)) {
        this.layoutIds.set(state, layoutId);
        projection.willUpdate();
        const takeOver = switchLayoutId(projection, layoutId);
        if (takeOver) this.takeOvers.push(takeOver);
        didSnapshot = true;
        continue;
      }
      if (state.props.drag || layoutDependency === undefined || layoutDependency !== prevDependency) {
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
  willUpdate(state) {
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
    const roots = new Set(this.releasedRoots);
    this.releasedRoots.clear();
    for (const state of this.states) {
      const root = this.nodes.get(state)?.root;
      if (root) roots.add(root);
    }
    for (const root of roots) root.didUpdate();
  }
  nodeFor(state) {
    return this.nodes.get(state);
  }
}
const layoutTracker = new LayoutTracker();

export { layoutTracker };
//# sourceMappingURL=layout.js.map

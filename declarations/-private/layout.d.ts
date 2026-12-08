/**
 * Drives projection nodes (layout animations, shared `layoutId` transitions
 * and drag measurement) from Ember's render cycle. Ported from
 * framer-motion's MeasureLayout (MIT, Copyright (c) 2018 Framer B.V.).
 */
import { type IProjectionNode } from 'motion-dom';
import type { MotionState } from './state.ts';
declare class LayoutTracker {
    private states;
    private nodes;
    private dependencies;
    private layoutIds;
    private takeOvers;
    private hasTakenAnySnapshot;
    private needsDidUpdate;
    private removeHook?;
    attach(state: MotionState): void;
    update(state: MotionState): void;
    /**
     * Stop driving an element's node (it keeps it, but leaves its group).
     */
    private release;
    private releasedRoots;
    detach(state: MotionState): void;
    /**
     * Before Glimmer renders: snapshot the layout of every element that might
     * change, like React's getSnapshotBeforeUpdate.
     */
    private snapshot;
    /**
     * Snapshot a single element now, e.g. as it starts to exit.
     */
    willUpdate(state: MotionState): void;
    /**
     * After Glimmer renders and new elements mount: measure and animate.
     */
    afterRender(): void;
    nodeFor(state: MotionState): IProjectionNode<unknown> | undefined;
}
export declare const layoutTracker: LayoutTracker;
export {};
//# sourceMappingURL=layout.d.ts.map
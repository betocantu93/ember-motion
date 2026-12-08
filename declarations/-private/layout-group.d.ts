import type { NodeGroup } from 'motion-dom';
/**
 * Values provided by `<LayoutGroup>`.
 */
export interface LayoutGroupValue {
    /** Prefixes the `layoutId` of every element inside. */
    id?: string;
    /** Members animate together when any of them changes layout. */
    group?: NodeGroup;
    /** Passed to projection nodes when they are created. */
    switchLayoutGroup?: unknown;
}
//# sourceMappingURL=layout-group.d.ts.map
/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature, VisualElementDragControls, type VisualElement } from 'motion-dom';
export declare class DragGesture extends Feature<HTMLElement> {
    controls: VisualElementDragControls;
    removeGroupControls: VoidFunction;
    removeListeners: VoidFunction;
    constructor(node: VisualElement<HTMLElement>);
    mount(): void;
    update(): void;
    unmount(): void;
}
//# sourceMappingURL=drag.d.ts.map
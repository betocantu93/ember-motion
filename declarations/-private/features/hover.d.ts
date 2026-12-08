/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature, type VisualElement } from 'motion-dom';
/**
 * Toggle `while{gesture}` and fire `on{gesture}{lifecycle}`, e.g.
 * `onHoverStart` or, with an empty lifecycle, `onTap`. A repeat fires the
 * callback but leaves `while{gesture}` active.
 */
export declare function handleGestureEvent(node: VisualElement<Element>, event: PointerEvent, gesture: 'Hover' | 'Tap', lifecycle: 'Start' | 'End' | 'Cancel' | '', isRepeat?: boolean): void;
export declare class HoverGesture extends Feature<Element> {
    mount(): void;
    unmount(): void;
}
//# sourceMappingURL=hover.d.ts.map
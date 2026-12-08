/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature } from 'motion-dom';
export declare class PressGesture extends Feature<Element> {
    /**
     * press() reads its options on each press, so this object is kept
     * and updated in place when props change.
     */
    private options;
    mount(): void;
    update(): void;
    unmount(): void;
}
//# sourceMappingURL=press.d.ts.map
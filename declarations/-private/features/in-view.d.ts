/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature } from 'motion-dom';
export declare class InViewFeature extends Feature<Element> {
    private hasEnteredView?;
    private isInView?;
    private stopObserver?;
    private startObserver;
    mount(): void;
    update(): void;
    unmount(): void;
}
//# sourceMappingURL=in-view.d.ts.map
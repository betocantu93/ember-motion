/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature } from 'motion-dom';
export declare class ExitAnimationFeature extends Feature<unknown> {
    private id;
    /**
     * The running exit animation, or true once it has completed.
     */
    private exit?;
    /**
     * Takes this component off its presence's list of children to wait for.
     */
    private stop?;
    update(): void;
    mount(): void;
    unmount(): void;
}
//# sourceMappingURL=exit.d.ts.map
/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { Feature, type PanInfo } from 'motion-dom';
export declare class PanGesture extends Feature<Element> {
    private session?;
    private removePointerDownListener;
    onPointerDown(pointerDownEvent: PointerEvent): void;
    createPanHandlers(): {
        onSessionStart: (event: PointerEvent, info: PanInfo) => void;
        onStart: (event: PointerEvent, info: PanInfo) => void;
        onMove: (event: PointerEvent, info: PanInfo) => void;
        onEnd: (event: PointerEvent, info: PanInfo) => void;
    };
    mount(): void;
    update(): void;
    unmount(): void;
}
//# sourceMappingURL=pan.d.ts.map
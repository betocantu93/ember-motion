import type { ModifierLike } from '@glint/template';
import type { MotionProps } from './types.ts';
export type MotionModifierSignature = {
    Element: Element;
    Args: {
        Named: MotionProps;
    };
};
/**
 * The internal modifier used by `<Motion>` and `<motion.*>`.
 */
export declare const motionModifier: ModifierLike<MotionModifierSignature & {
    Args: {
        Named: {
            __props?: unknown;
        };
    };
}>;
//# sourceMappingURL=motion-modifier.d.ts.map
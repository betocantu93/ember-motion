import type { AnimationDefinition, DOMKeyframesDefinition, LegacyAnimationControls, MotionNodeOptions, MotionValue, Transition, VariantLabels, Variants } from 'motion-dom';
export type MotionStyle = {
    [key: string]: string | number | MotionValue | null | undefined;
};
export type TargetAndTransition = DOMKeyframesDefinition & {
    transition?: Transition;
    transitionEnd?: Record<string, unknown>;
};
/**
 * The arguments accepted by `<motion.div>`, `<Motion>` and `{{motion}}`.
 * These mirror the props of Motion for React's `motion` component.
 */
export interface MotionProps extends Omit<MotionNodeOptions, 'style' | 'initial' | 'animate' | 'exit' | 'variants' | 'transition'> {
    /** Values to set on mount, a variant label, or `false` to start from `animate`. */
    initial?: boolean | VariantLabels | TargetAndTransition;
    /** Values to animate to, a variant label, or animation controls. */
    animate?: VariantLabels | TargetAndTransition | LegacyAnimationControls | boolean;
    /** Values to animate to when removed inside `<AnimatePresence>`. */
    exit?: VariantLabels | TargetAndTransition;
    /** Named targets. */
    variants?: Variants;
    /** Default transition for this element's animations. */
    transition?: Transition;
    /** Styles, including transforms like `x` and motion values. */
    style?: MotionStyle;
    /** Vue-style alias of `whileTap`. */
    whilePress?: VariantLabels | TargetAndTransition;
    /** Vue-style aliases of `onTapStart`/`onTap`/`onTapCancel`. */
    onPressStart?: (event: PointerEvent, info: unknown) => void;
    onPress?: (event: PointerEvent, info: unknown) => void;
    onPressCancel?: (event: PointerEvent, info: unknown) => void;
    /** A value passed to dynamic variants. */
    custom?: unknown;
    /** Set to `false` to stop inheriting variant labels from the parent. */
    inherit?: boolean;
    [key: string]: unknown;
}
export type { AnimationDefinition };
//# sourceMappingURL=types.d.ts.map
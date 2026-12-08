import { type ReducedMotionConfig, type Transition } from 'motion-dom';
/**
 * Values provided by `<MotionConfig>`.
 */
export interface MotionConfigValue {
    /** Default transition for every motion element inside. */
    transition?: Transition;
    /** `"user"` follows the device setting, `"always"` and `"never"` force it. */
    reducedMotion?: ReducedMotionConfig;
    /** Skip every animation, jumping straight to its target. */
    skipAnimations?: boolean;
    /** Transform pointer points, e.g. for a scaled container. */
    transformPagePoint?: (point: {
        x: number;
        y: number;
    }) => {
        x: number;
        y: number;
    };
    /** A CSP nonce for styles ember-motion injects. */
    nonce?: string;
}
/**
 * Merge nested `<MotionConfig>` values, closest first, as framer-motion's
 * MotionConfig does: inner values override outer ones (args that weren't
 * passed don't), and a transition with `inherit: true` is shallow-merged
 * with the parent's.
 */
export declare function mergeConfigs(values: MotionConfigValue[]): MotionConfigValue;
//# sourceMappingURL=config.d.ts.map
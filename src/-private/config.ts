import type { ReducedMotionConfig, Transition } from 'motion-dom';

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
  transformPagePoint?: (point: { x: number; y: number }) => { x: number; y: number };
  /** A CSP nonce for styles ember-motion injects. */
  nonce?: string;
}

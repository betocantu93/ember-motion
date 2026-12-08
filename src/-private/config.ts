import {
  resolveTransition,
  type ReducedMotionConfig,
  type Transition,
} from 'motion-dom';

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
  transformPagePoint?: (point: { x: number; y: number }) => {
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
export function mergeConfigs(values: MotionConfigValue[]): MotionConfigValue {
  const config: MotionConfigValue = {};
  for (let i = values.length - 1; i >= 0; i--) {
    const value = values[i]!;
    for (const key of Object.keys(value) as (keyof MotionConfigValue)[]) {
      const next = value[key];
      if (next === undefined) continue;
      (config as Record<string, unknown>)[key] =
        key === 'transition'
          ? resolveTransition(next as Transition, config.transition)
          : next;
    }
  }
  return config;
}

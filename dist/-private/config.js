import { resolveTransition } from 'motion-dom';

/**
 * Values provided by `<MotionConfig>`.
 */

/**
 * Merge nested `<MotionConfig>` values, closest first, as framer-motion's
 * MotionConfig does: inner values override outer ones (args that weren't
 * passed don't), and a transition with `inherit: true` is shallow-merged
 * with the parent's.
 */
function mergeConfigs(values) {
  const config = {};
  for (let i = values.length - 1; i >= 0; i--) {
    const value = values[i];
    for (const key of Object.keys(value)) {
      const next = value[key];
      if (next === undefined) continue;
      config[key] = key === 'transition' ? resolveTransition(next, config.transition) : next;
    }
  }
  return config;
}

export { mergeConfigs };
//# sourceMappingURL=config.js.map

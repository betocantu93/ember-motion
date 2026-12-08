import Motion from '../components/motion.js';
import { asMotionModifier } from './modifier.js';

const cache = new Map();
const notTags = new Set(['then', 'toJSON', 'constructor', 'valueOf', 'toString', 'prototype']);
const isTagName = key => /^[a-zA-Z][a-zA-Z0-9-]*$/.test(key) && !notTags.has(key);
function componentFor(tag) {
  let component = cache.get(tag);
  if (!component) {
    component = class extends Motion {
      get tag() {
        return tag;
      }
    };
    Object.defineProperty(component, 'name', {
      value: `motion.${tag}`
    });
    cache.set(tag, component);
  }
  return component;
}

/**
 * `motion` is both a namespace of components and a modifier:
 *
 * ```gjs
 * <motion.div @animate={{hash x=100}} />
 * <div {{motion animate=(hash x=100)}}></div>
 * ```
 */
const motion = asMotionModifier(new Proxy({}, {
  get(target, key) {
    if (typeof key !== 'string' || !isTagName(key)) {
      return Reflect.get(target, key);
    }
    return componentFor(key);
  }
}));

export { motion };
//# sourceMappingURL=motion-namespace.js.map

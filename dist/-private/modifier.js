import { capabilities, setModifierManager } from '@ember/modifier';
import { MotionState, snapshotValue } from './state.js';
import { findBlocks } from './context.js';

/** Args that configure the component, not the element. */
const componentOnly = new Set(['tag', 'as']);

/**
 * Read every arg (consuming its tracked state) into a plain props object.
 */
function readProps(named) {
  const source = named.__props ?? named;
  const props = {};
  for (const key of Object.keys(source)) {
    if (key === '__props' || componentOnly.has(key)) continue;
    const value = source[key];
    // Motion values, elements, refs and controls pass through untouched.
    props[key] = key === 'style' || key === 'initial' || key === 'animate' || key === 'exit' || key === 'variants' || key === 'transition' || key.startsWith('while') || key === 'viewport' || key === 'dragTransition' || key === 'dragElastic' || key === 'tap' ? snapshotValue(value) : value;
  }
  return props;
}
/**
 * Read the args of every `<MotionConfig>` around `element`, so the modifier
 * updates (and the element picks up the new config) when they change, as
 * React re-renders context consumers.
 */
function consumeConfig(element) {
  for (const block of findBlocks(element, 'config')) {
    const value = block.value;
    for (const key of Object.keys(value)) snapshotValue(value[key]);
  }
}
class MotionModifierManager {
  capabilities = capabilities('3.22');
  createModifier() {
    return {};
  }
  installModifier(bucket, element, args) {
    bucket.element = element;
    consumeConfig(element);
    const state = new MotionState(element, readProps(args.named));
    state.liveArgs = args.named.__props ?? args.named;
    bucket.state = state;
  }
  updateModifier(bucket, args) {
    if (bucket.element) consumeConfig(bucket.element);
    bucket.state?.setProps(readProps(args.named));
  }
  destroyModifier(bucket) {
    bucket.state?.willDestroy();
  }
}
const manager = new MotionModifierManager();

/**
 * Make `target` usable as the `{{motion}}` modifier.
 */
function asMotionModifier(target) {
  return setModifierManager(() => manager, target);
}

export { asMotionModifier, readProps };
//# sourceMappingURL=modifier.js.map

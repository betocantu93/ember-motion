import { capabilities, setModifierManager } from '@ember/modifier';
import { MotionState, snapshotValue } from './state.ts';
import { findBlocks } from './context.ts';
import type { MotionProps } from './types.ts';

type Named = Record<string, unknown>;

/** Args that configure the component, not the element. */
const componentOnly = new Set(['tag', 'as']);

/**
 * Read every arg (consuming its tracked state) into a plain props object.
 */
export function readProps(named: Named): MotionProps {
  const source = (named.__props as Named | undefined) ?? named;
  const props: Record<string, unknown> = {};
  for (const key of Object.keys(source)) {
    if (key === '__props' || componentOnly.has(key)) continue;
    const value = source[key];
    // Motion values, elements, refs and controls pass through untouched.
    props[key] =
      key === 'style' ||
      key === 'initial' ||
      key === 'animate' ||
      key === 'exit' ||
      key === 'variants' ||
      key === 'transition' ||
      key.startsWith('while') ||
      key === 'viewport' ||
      key === 'dragTransition' ||
      key === 'dragElastic' ||
      key === 'tap'
        ? snapshotValue(value)
        : value;
  }
  return props as MotionProps;
}

interface Bucket {
  state?: MotionState;
  element?: Element;
}

/**
 * Read the args of every `<MotionConfig>` around `element`, so the modifier
 * updates (and the element picks up the new config) when they change, as
 * React re-renders context consumers.
 */
function consumeConfig(element: Element) {
  for (const block of findBlocks(element, 'config')) {
    const value = block.value as Record<string, unknown>;
    for (const key of Object.keys(value)) snapshotValue(value[key]);
  }
}

class MotionModifierManager {
  capabilities = capabilities('3.22');

  createModifier(): Bucket {
    return {};
  }

  installModifier(bucket: Bucket, element: Element, args: { named: Named }) {
    bucket.element = element;
    consumeConfig(element);
    const state = new MotionState(
      element as HTMLElement | SVGElement,
      readProps(args.named) as never,
    );
    state.liveArgs = (args.named.__props as Named | undefined) ?? args.named;
    bucket.state = state;
  }

  updateModifier(bucket: Bucket, args: { named: Named }) {
    if (bucket.element) consumeConfig(bucket.element);
    bucket.state?.setProps(readProps(args.named) as never);
  }

  destroyModifier(bucket: Bucket) {
    bucket.state?.willDestroy();
  }
}

const manager = new MotionModifierManager();

/**
 * Make `target` usable as the `{{motion}}` modifier.
 */
export function asMotionModifier<T extends object>(target: T): T {
  return setModifierManager(() => manager, target);
}

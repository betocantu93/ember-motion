import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import type { ReducedMotionConfig, Transition } from 'motion-dom';
import { ContextBlock } from '../-private/context.ts';
import type { MotionConfigValue } from '../-private/config.ts';

export interface MotionConfigSignature {
  Args: MotionConfigValue & {
    transition?: Transition;
    reducedMotion?: ReducedMotionConfig;
  };
  Blocks: { default: [] };
}

/**
 * Sets configuration for every motion element inside it.
 *
 * ```gjs
 * <MotionConfig @transition={{hash duration=0.3}} @reducedMotion="user">
 *   ...
 * </MotionConfig>
 * ```
 */
export default class MotionConfig extends Component<MotionConfigSignature> {
  block = new ContextBlock<'config', MotionConfigValue>('config', {});

  constructor(owner: Owner, args: MotionConfigSignature['Args']) {
    super(owner, args);
    // eslint-disable-next-line @typescript-eslint/no-this-alias
    const component = this;
    const value: MotionConfigValue = {};
    for (const key of [
      'transition',
      'reducedMotion',
      'skipAnimations',
      'transformPagePoint',
      'nonce',
    ] as const) {
      Object.defineProperty(value, key, {
        enumerable: true,
        get: () => component.args[key],
      });
    }
    this.block.value = value;
  }

  <template>{{this.block.start}}{{yield}}{{this.block.end}}</template>
}

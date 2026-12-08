import Component from '@glimmer/component';
import { ContextBlock } from '../-private/context.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * Sets configuration for every motion element inside it.
 *
 * ```gjs
 * <MotionConfig @transition={{hash duration=0.3}} @reducedMotion="user">
 *   ...
 * </MotionConfig>
 * ```
 */
class MotionConfig extends Component {
  block = new ContextBlock('config', {});
  constructor(owner, args) {
    super(owner, args);
    // eslint-disable-next-line @typescript-eslint/no-this-alias
    const component = this;
    const value = {};
    for (const key of ['transition', 'reducedMotion', 'skipAnimations', 'transformPagePoint', 'nonce']) {
      Object.defineProperty(value, key, {
        enumerable: true,
        get: () => component.args[key]
      });
    }
    this.block.value = value;
  }
  static {
    setComponentTemplate(precompileTemplate("{{this.block.start}}{{yield}}{{this.block.end}}", {
      strictMode: true
    }), this);
  }
}

export { MotionConfig as default };
//# sourceMappingURL=motion-config.js.map

import Component from '@glimmer/component';
import { Presence } from '../-private/presence.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * Animates elements as they're removed from the DOM.
 *
 * ```gjs
 * <AnimatePresence>
 *   {{#if this.isVisible}}
 *     <motion.div @exit={{hash opacity=0}} />
 *   {{/if}}
 * </AnimatePresence>
 * ```
 */
class AnimatePresence extends Component {
  presence = new Presence(() => ({
    initial: this.args.initial,
    custom: this.args.custom,
    mode: this.args.mode,
    onExitComplete: this.args.onExitComplete,
    anchorX: this.args.anchorX,
    anchorY: this.args.anchorY,
    propagate: this.args.propagate
  }));
  willDestroy() {
    super.willDestroy();
    this.presence.isComponentDestroyed = true;
    this.presence.destroy();
  }
  static {
    setComponentTemplate(precompileTemplate("{{this.presence.block.start}}{{yield}}{{this.presence.block.end}}", {
      strictMode: true
    }), this);
  }
}

export { AnimatePresence as default };
//# sourceMappingURL=animate-presence.js.map

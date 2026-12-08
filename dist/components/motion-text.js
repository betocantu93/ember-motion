import Component from '@glimmer/component';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * Renders a motion value as text, updating it outside of Glimmer's render
 * cycle, like rendering a motion value as a child in Motion for React.
 *
 * ```gjs
 * <MotionText @value={{this.count}} />
 * ```
 */
class MotionText extends Component {
  node = typeof document !== 'undefined' ? document.createTextNode('') : undefined;
  subscribed;
  unsubscribe;
  /* eslint-disable ember/no-side-effects -- rendering subscribes to the value, so the text node updates outside of Glimmer */
  get text() {
    const value = this.args.value;
    if (value !== this.subscribed) {
      this.unsubscribe?.();
      this.subscribed = value;
      this.unsubscribe = value?.on('change', latest => {
        if (this.node) this.node.data = String(latest);
      });
    }
    if (this.node) {
      this.node.data = String(value?.get() ?? '');
      return this.node;
    }
    return String(value?.get() ?? '');
  }
  /* eslint-enable ember/no-side-effects */
  willDestroy() {
    super.willDestroy();
    this.unsubscribe?.();
  }
  static {
    setComponentTemplate(precompileTemplate("{{this.text}}", {
      strictMode: true
    }), this);
  }
}

export { MotionText as default };
//# sourceMappingURL=motion-text.js.map

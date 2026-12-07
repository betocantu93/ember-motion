import Component from '@glimmer/component';
import type { MotionValue } from 'motion-dom';

export interface MotionTextSignature {
  Args: {
    /** The motion value to render. */
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    value: MotionValue<any>;
  };
}

/**
 * Renders a motion value as text, updating it outside of Glimmer's render
 * cycle, like rendering a motion value as a child in Motion for React.
 *
 * ```gjs
 * <MotionText @value={{this.count}} />
 * ```
 */
export default class MotionText extends Component<MotionTextSignature> {
  node =
    typeof document !== 'undefined' ? document.createTextNode('') : undefined;
  private subscribed?: MotionValue<unknown>;
  private unsubscribe?: () => void;

  /* eslint-disable ember/no-side-effects -- rendering subscribes to the value, so the text node updates outside of Glimmer */
  get text() {
    const value = this.args.value;
    if (value !== this.subscribed) {
      this.unsubscribe?.();
      this.subscribed = value;
      this.unsubscribe = value?.on('change', (latest) => {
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

  <template>{{this.text}}</template>
}

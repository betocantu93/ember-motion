import { Feature, addDomEvent } from 'motion-dom';
import { pipe } from 'motion-utils';

/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
class FocusGesture extends Feature {
  isActive;
  onFocus() {
    let isFocusVisible;

    /**
     * If this element doesn't match focus-visible then don't
     * apply whileHover. But, if matches throws that focus-visible
     * is not a valid selector then in that browser outline styles will be applied
     * to the element by default and we want to match that behaviour with whileFocus.
     */
    try {
      isFocusVisible = this.node.current.matches(':focus-visible');
    } catch {
      isFocusVisible = true;
    }
    if (!isFocusVisible || !this.node.animationState) return;
    void this.node.animationState.setActive('whileFocus', true);
    this.isActive = true;
  }
  onBlur() {
    if (!this.isActive || !this.node.animationState) return;
    void this.node.animationState.setActive('whileFocus', false);
    this.isActive = false;
  }
  mount() {
    this.unmount = pipe(addDomEvent(this.node.current, 'focus', () => this.onFocus()), addDomEvent(this.node.current, 'blur', () => this.onBlur()));
  }
  unmount() {}
}

export { FocusGesture };
//# sourceMappingURL=focus.js.map

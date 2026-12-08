import { variantPriorityOrder, setFeatureDefinitions } from 'motion-dom';
import { AnimationFeature } from './animation.js';
import { ExitAnimationFeature } from './exit.js';
import { HoverGesture } from './hover.js';
import { PressGesture } from './press.js';
import { FocusGesture } from './focus.js';
import { InViewFeature } from './in-view.js';
import { PanGesture } from './pan.js';
import { DragGesture } from './drag.js';

const featureProps = {
  animation: ['variants', ...variantPriorityOrder],
  exit: ['exit'],
  drag: ['drag', 'dragControls'],
  focus: ['whileFocus'],
  hover: ['whileHover', 'onHoverStart', 'onHoverEnd'],
  tap: ['whileTap', 'onTap', 'onTapStart', 'onTapCancel'],
  pan: ['onPan', 'onPanStart', 'onPanSessionStart', 'onPanEnd'],
  inView: ['whileInView', 'onViewportEnter', 'onViewportLeave']
};
const features = {
  animation: AnimationFeature,
  exit: ExitAnimationFeature,
  drag: DragGesture,
  focus: FocusGesture,
  hover: HoverGesture,
  tap: PressGesture,
  pan: PanGesture,
  inView: InViewFeature
};

/**
 * Register every feature with motion-dom, so a VisualElement creates the
 * ones its props enable. ember-motion has no `m`/LazyMotion split: bundlers
 * tree-shake per entry point instead.
 */
function initFeatures() {
  const definitions = {};
  for (const key in featureProps) {
    const names = featureProps[key];
    definitions[key] = {
      isEnabled: props => names.some(name => Boolean(props[name])),
      Feature: features[key]
    };
  }
  setFeatureDefinitions(definitions);
}

export { initFeatures };
//# sourceMappingURL=index.js.map

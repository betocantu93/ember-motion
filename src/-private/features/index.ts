import { setFeatureDefinitions, variantPriorityOrder } from 'motion-dom';
import { AnimationFeature } from './animation.ts';
import { ExitAnimationFeature } from './exit.ts';
import { HoverGesture } from './hover.ts';
import { PressGesture } from './press.ts';
import { FocusGesture } from './focus.ts';
import { InViewFeature } from './in-view.ts';
import { PanGesture } from './pan.ts';
import { DragGesture } from './drag.ts';

type Props = Record<string, unknown>;

const featureProps = {
  animation: ['variants', ...variantPriorityOrder],
  exit: ['exit'],
  drag: ['drag', 'dragControls'],
  focus: ['whileFocus'],
  hover: ['whileHover', 'onHoverStart', 'onHoverEnd'],
  tap: ['whileTap', 'onTap', 'onTapStart', 'onTapCancel'],
  pan: ['onPan', 'onPanStart', 'onPanSessionStart', 'onPanEnd'],
  inView: ['whileInView', 'onViewportEnter', 'onViewportLeave'],
} as const;

const features = {
  animation: AnimationFeature,
  exit: ExitAnimationFeature,
  drag: DragGesture,
  focus: FocusGesture,
  hover: HoverGesture,
  tap: PressGesture,
  pan: PanGesture,
  inView: InViewFeature,
};

/**
 * Register every feature with motion-dom, so a VisualElement creates the
 * ones its props enable. ember-motion has no `m`/LazyMotion split: bundlers
 * tree-shake per entry point instead.
 */
export function initFeatures() {
  const definitions: Record<string, unknown> = {};
  for (const key in featureProps) {
    const names = featureProps[
      key as keyof typeof featureProps
    ] as readonly string[];
    definitions[key] = {
      isEnabled: (props: Props) => names.some((name) => Boolean(props[name])),
      Feature: features[key as keyof typeof features],
    };
  }
  setFeatureDefinitions(definitions as never);
}

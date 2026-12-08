/**
 * ember-motion: an Ember port of Motion (https://motion.dev).
 */

// Motion's framework-agnostic API: animate, scroll, inView, stagger, spring,
// motionValue, transform, mix, easing functions and more.
export * from 'motion';

// Ember components and modifiers.
export { motion } from './-private/motion-namespace.ts';
export type {
  MotionNamespace,
  MotionComponents,
} from './-private/motion-namespace.ts';
export { default as Motion } from './components/motion.gts';
export { default as AnimatePresence } from './components/animate-presence.gts';
export { default as MotionConfig } from './components/motion-config.gts';
export { default as LayoutGroup } from './components/layout-group.gts';
export type { MotionProps, MotionStyle } from './-private/types.ts';
export type { MotionConfigValue } from './-private/config.ts';
export { default as MotionText } from './components/motion-text.gts';
export {
  PresenceHandle,
  usePresence,
  useIsPresent,
  usePresenceData,
} from './-private/use-presence.ts';
export type {
  SafeToRemove,
  UsePresenceOptions,
  PresenceModifier,
} from './-private/use-presence.ts';
export { Reorder } from './components/reorder.ts';
export { default as ReorderGroup } from './components/reorder-group.gts';
export { default as ReorderItem } from './components/reorder-item.gts';
export type { ReorderAxis } from './-private/reorder/types.ts';
export { checkReorder } from './-private/reorder/check-reorder.ts';

// Equivalents of Motion for React's hooks.
export {
  MotionRef,
  createRef,
  useMotionValue,
  useTransform,
  useSpring,
  useFollowValue,
  useMotionTemplate,
  useVelocity,
  useTime,
  useMotionValueEvent,
  trackedValue,
  useAnimationFrame,
  useScroll,
  useInView,
  InViewState,
  useAnimate,
  useScopeMotion,
  ScopeMotionState,
  animationControls,
  useAnimationControls,
  useAnimation,
  DragControls,
  useDragControls,
  useReducedMotion,
  useCycle,
} from './-private/hooks.ts';
export type {
  UseScrollOptions,
  UseInViewOptions,
  ElementRef,
} from './-private/hooks.ts';

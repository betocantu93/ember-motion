// For apps that still use loose-mode (.hbs) templates with Glint: import
// this registry into your own to type ember-motion's components and the
// `{{motion}}` modifier. Strict-mode (.gjs/.gts) apps import what they use.
// See https://typed-ember.gitbook.io/glint/environments/ember/authoring-addons

import type Motion from './components/motion.gts';
import type AnimatePresence from './components/animate-presence.gts';
import type MotionConfig from './components/motion-config.gts';
import type LayoutGroup from './components/layout-group.gts';
import type MotionText from './components/motion-text.gts';
import type ReorderGroup from './components/reorder-group.gts';
import type ReorderItem from './components/reorder-item.gts';
import type { motion } from './index.ts';

export default interface Registry {
  Motion: typeof Motion;
  AnimatePresence: typeof AnimatePresence;
  MotionConfig: typeof MotionConfig;
  LayoutGroup: typeof LayoutGroup;
  MotionText: typeof MotionText;
  ReorderGroup: typeof ReorderGroup;
  ReorderItem: typeof ReorderItem;
  motion: typeof motion;
}

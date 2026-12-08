import type Motion from './components/motion';
import type AnimatePresence from './components/animate-presence';
import type MotionConfig from './components/motion-config';
import type LayoutGroup from './components/layout-group';
import type MotionText from './components/motion-text';
import type ReorderGroup from './components/reorder-group';
import type ReorderItem from './components/reorder-item';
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
//# sourceMappingURL=template-registry.d.ts.map
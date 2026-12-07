import type { DefaultTheme } from 'vitepress';

/**
 * The docs mirror the structure of Motion's documentation (motion.dev/docs),
 * with React's components and hooks mapped to their Ember equivalents.
 */
export const sidebar: DefaultTheme.Sidebar = [
  {
    text: 'Get started',
    items: [
      { text: 'Introduction', link: '/docs/' },
      { text: 'Installation', link: '/docs/installation' },
      { text: 'Quick start', link: '/docs/quick-start' },
      { text: 'Coming from React or Vue', link: '/docs/coming-from-react' },
      { text: 'Examples gallery', link: '/docs/examples/' },
    ],
  },
  {
    text: 'Animation',
    items: [
      { text: 'Overview', link: '/docs/animation' },
      { text: 'Transitions', link: '/docs/transitions' },
      { text: 'Variants', link: '/docs/variants' },
      { text: 'Gestures', link: '/docs/gestures' },
      { text: 'Exit animations', link: '/docs/exit-animations' },
      { text: 'Layout animations', link: '/docs/layout-animations' },
      { text: 'Scroll animations', link: '/docs/scroll-animations' },
      { text: 'SVG animation', link: '/docs/svg-animation' },
    ],
  },
  {
    text: 'Components',
    items: [
      { text: 'motion', link: '/docs/motion-component' },
      { text: '{{motion}} modifier', link: '/docs/motion-modifier' },
      { text: 'AnimatePresence', link: '/docs/animate-presence' },
      { text: 'LayoutGroup', link: '/docs/layout-group' },
      { text: 'MotionConfig', link: '/docs/motion-config' },
      { text: 'Reorder', link: '/docs/reorder' },
      { text: 'MotionText', link: '/docs/motion-text' },
    ],
  },
  {
    text: 'Motion values',
    items: [
      { text: 'Overview', link: '/docs/motion-value' },
      { text: 'useMotionTemplate', link: '/docs/use-motion-template' },
      { text: 'useMotionValueEvent', link: '/docs/use-motion-value-event' },
      { text: 'useScroll', link: '/docs/use-scroll' },
      { text: 'useSpring', link: '/docs/use-spring' },
      { text: 'useTime', link: '/docs/use-time' },
      { text: 'useTransform', link: '/docs/use-transform' },
      { text: 'useVelocity', link: '/docs/use-velocity' },
      { text: 'trackedValue', link: '/docs/tracked-value' },
    ],
  },
  {
    text: 'Hooks',
    items: [
      { text: 'createRef', link: '/docs/create-ref' },
      { text: 'useAnimate', link: '/docs/use-animate' },
      { text: 'useAnimationControls', link: '/docs/use-animation-controls' },
      { text: 'useAnimationFrame', link: '/docs/use-animation-frame' },
      { text: 'useCycle', link: '/docs/use-cycle' },
      { text: 'useDragControls', link: '/docs/use-drag-controls' },
      { text: 'useInView', link: '/docs/use-in-view' },
      { text: 'usePresence', link: '/docs/use-presence' },
      { text: 'useReducedMotion', link: '/docs/use-reduced-motion' },
    ],
  },
  {
    text: 'JavaScript',
    collapsed: true,
    items: [
      { text: 'animate', link: '/docs/animate' },
      { text: 'scroll', link: '/docs/scroll' },
      { text: 'inView', link: '/docs/in-view' },
      { text: 'hover & press', link: '/docs/hover-press' },
      { text: 'stagger', link: '/docs/stagger' },
      { text: 'spring & easing', link: '/docs/easing-functions' },
      { text: 'transform & mix', link: '/docs/transform' },
      { text: 'motionValue', link: '/docs/motion-value-vanilla' },
      { text: 'frame', link: '/docs/frame' },
    ],
  },
  {
    text: 'Guides',
    items: [
      { text: 'Accessibility', link: '/docs/accessibility' },
      { text: 'Performance', link: '/docs/performance' },
      { text: 'Testing', link: '/docs/testing' },
      { text: 'TypeScript & Glint', link: '/docs/typescript' },
      { text: 'How it works', link: '/docs/how-it-works' },
    ],
  },
];

export const examplesSidebar: DefaultTheme.SidebarItem[] = [
  {
    text: 'Examples',
    items: [
      { text: 'Gallery', link: '/docs/examples/' },
      { text: 'Gestures & physics', link: '/docs/examples/gestures' },
      { text: 'Layout & UI', link: '/docs/examples/layout' },
      { text: 'Scroll, SVG & text', link: '/docs/examples/scroll-svg-text' },
      { text: 'Liquid glass', link: '/docs/examples/liquid-glass' },
    ],
  },
  {
    text: 'Back to the docs',
    items: [{ text: 'Introduction', link: '/docs/' }],
  },
];

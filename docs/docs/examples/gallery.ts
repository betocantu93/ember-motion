/**
 * The cards on the Examples gallery page. `name` is the demo's path in
 * docs/demos; `href` points at the example's section, which shows its source.
 */
type Item = {
  name: string;
  title: string;
  blurb: string;
  href: string;
  tags: string[];
  zoom?: number;
};
type Group = { id: string; title: string; lede: string; items: Item[] };

const item = (
  page: string,
  anchor: string,
  name: string,
  title: string,
  blurb: string,
  tags: string[],
): Item => ({
  name: `examples/${page}/${name}`,
  title,
  blurb,
  href: `/docs/examples/${page}#${anchor}`,
  tags,
});

const glass = (a: string, n: string, t: string, b: string, tags: string[]) =>
  item('liquid-glass', a, n, t, b, tags);
const gest = (a: string, n: string, t: string, b: string, tags: string[]) =>
  item('gestures', a, n, t, b, tags);
const lay = (a: string, n: string, t: string, b: string, tags: string[]) =>
  item('layout', a, n, t, b, tags);
const sst = (a: string, n: string, t: string, b: string, tags: string[]) =>
  item('scroll-svg-text', a, n, t, b, tags);

/** Demos taller than a card's preview, shown smaller so they fit. */
const zooms: Record<string, number> = { 'examples/liquid-glass/tab-bar': 0.4 };

export const groups: Group[] = [
  {
    id: 'liquid-glass',
    title: 'Liquid glass',
    lede: 'Translucent glass that bends what is behind it, and moves like a drop of liquid.',
    items: [
      glass(
        'glass-tab-bar',
        'tab-bar',
        'Glass tab bar',
        'A droplet glides between tabs, stretching with its speed and magnifying the icon beneath. Scroll the feed and the bar shrinks to a pill.',
        ['@layoutId', 'useVelocity', 'useScroll'],
      ),
      glass(
        'liquid-lens',
        'lens',
        'Liquid lens',
        'Drag a refracting magnifier over a mosaic. It squishes along its path and jiggles when you let go.',
        ['@drag', 'useSpring', 'useMotionTemplate'],
      ),
      glass(
        'liquid-controls',
        'controls',
        'Liquid controls',
        'Switch and slider thumbs that turn into clear lenses while you hold them.',
        ['@whileTap', '@drag', 'useTransform'],
      ),
      glass(
        'morphing-glass-menu',
        'menu',
        'Morphing glass menu',
        'A round glass button blooms into a menu panel, its frost deepening as it grows.',
        ['@layoutId', 'AnimatePresence', 'stagger'],
      ),
      glass(
        'gooey-glass-actions',
        'gooey-actions',
        'Gooey glass actions',
        'One button splits into droplets that neck, peel away and merge back together.',
        ['useSpring', '@animate'],
      ),
    ],
  },
  {
    id: 'gestures',
    title: 'Gestures & physics',
    lede: 'Things to grab, fling and poke, all driven by springs.',
    items: [
      gest(
        'magnifying-dock',
        'dock',
        'Magnifying dock',
        'Icons swell and lift as the pointer sweeps past them.',
        ['useMotionValue', 'useTransform', 'useSpring'],
      ),
      gest(
        '3d-tilt-card',
        'tilt-card',
        '3D tilt card',
        'A card that tilts toward the pointer, with moving glare and parallax layers.',
        ['useTransform', 'useMotionTemplate'],
      ),
      gest(
        'swipe-deck',
        'swipe-deck',
        'Swipe deck',
        'Fling cards left or right; they rotate, stamp and fly off as the next springs up.',
        ['@drag', 'AnimatePresence', '@custom'],
      ),
      gest(
        'spring-playground',
        'spring-playground',
        'Spring playground',
        'Stretch a ball on an elastic band and tune its stiffness and damping live.',
        ['@drag', '@dragSnapToOrigin', '@dragTransition'],
      ),
      gest(
        'gooey-cursor',
        'gooey-cursor',
        'Gooey cursor',
        'Blobs chase the pointer on different springs and melt into each other.',
        ['useSpring', 'useVelocity'],
      ),
      gest(
        'magnetic-buttons',
        'magnetic-buttons',
        'Magnetic buttons',
        'Buttons that lean toward the pointer and wobble back when it leaves.',
        ['useSpring', '@whileTap'],
      ),
      gest(
        'pull-to-refresh',
        'pull-to-refresh',
        'Pull to refresh',
        'A rubber-band feed that holds open with a spinner, then springs in fresh content.',
        ['@drag', '@dragElastic', 'animate'],
      ),
      gest(
        'drag-to-trash',
        'drag-to-trash',
        'Drag to trash',
        'Files shrink as they near the bin, the lid lifts, and drops land with a satisfying exit.',
        ['@whileDrag', 'AnimatePresence'],
      ),
      gest(
        'micro-interactions',
        'micro-interactions',
        'Micro-interactions',
        'A sliding switch, a self-drawing tick and a like button that bursts into sparks.',
        ['@layout', 'pathLength', 'stagger'],
      ),
    ],
  },
  {
    id: 'layout',
    title: 'Layout & UI',
    lede: 'Interfaces that rearrange themselves without a single jump cut.',
    items: [
      lay(
        'card-to-detail',
        'card-expand',
        'Card to detail',
        'A card, its artwork and its title morph into a full detail panel, and back.',
        ['@layoutId', 'AnimatePresence'],
      ),
      lay(
        'morphing-pill',
        'morph-pill',
        'Morphing pill',
        'One pill reshapes between idle, timer, music and search states.',
        ['@layout', 'useTime', 'MotionText'],
      ),
      lay(
        'kanban-board',
        'kanban',
        'Kanban board',
        'Drag cards between columns and they fly to their new slot.',
        ['@layoutId', '@drag'],
      ),
      lay(
        'command-palette',
        'command-palette',
        'Command palette',
        'Results reflow as you type, with a highlight that follows the keyboard.',
        ['@layoutId', 'popLayout'],
      ),
      lay(
        'shuffle-grid',
        'shuffle-grid',
        'Shuffle grid',
        'Shuffle, sort, group and filter sixteen tiles that each find their way home.',
        ['@layout', 'popLayout'],
      ),
      lay(
        'toast-stack',
        'toast-stack',
        'Toast stack',
        'Stacked notifications fan out on hover and swipe away.',
        ['@layout', '@drag', '@custom'],
      ),
      lay(
        'animated-tabs',
        'tabs',
        'Animated tabs',
        'A gradient pill glides between tabs while panels slide in by direction.',
        ['@layoutId', 'AnimatePresence'],
      ),
      lay(
        'multi-step-form',
        'stepper',
        'Multi-step form',
        'Steps slide forwards and back, with a progress ring and a tick that draws itself.',
        ['wait', '@custom', '@layoutId'],
      ),
      lay(
        'accordion',
        'accordion',
        'Accordion',
        'Answers open to their natural height as their lines blur in one by one.',
        ['height: auto', 'stagger'],
      ),
    ],
  },
  {
    id: 'scroll-svg-text',
    title: 'Scroll, SVG & text',
    lede: 'Scroll-driven scenes, self-drawing art and kinetic type.',
    items: [
      sst(
        'parallax-sunset',
        'parallax',
        'Parallax sunset',
        'Hills, sun, birds and stars drift at different speeds as day turns to night.',
        ['useScroll', 'useTransform', 'useSpring'],
      ),
      sst(
        'horizontal-scroll-gallery',
        'horizontal-gallery',
        'Horizontal gallery',
        'Scroll down to slide a strip of cards sideways; they lean with your speed.',
        ['useScroll', 'useVelocity'],
      ),
      sst(
        'scroll-timeline',
        'scroll-timeline',
        'Scroll timeline',
        'A winding trail draws itself as you scroll, revealing stops along the way.',
        ['pathLength', '@whileInView'],
      ),
      sst(
        'line-drawing',
        'line-drawing',
        'Line drawing',
        'A campfire sketches itself stroke by stroke, then fills with colour.',
        ['pathLength', 'variants'],
      ),
      sst(
        'morphing-shapes',
        'morph',
        'Morphing shapes',
        'Circle, flower, star, heart and blob melt into each other with a springy overshoot.',
        ['@animate', 'd'],
      ),
      sst(
        'split-text-reveal',
        'split-text',
        'Split-text reveal',
        'Letters flip in one by one in 3D, with a typewriter subtitle.',
        ['stagger', 'AnimatePresence'],
      ),
      sst(
        'odometer-and-progress-ring',
        'odometer',
        'Odometer',
        'Rolling digit wheels and a progress ring, all on springs.',
        ['useSpring', 'MotionText'],
      ),
      sst(
        'velocity-marquee',
        'marquee',
        'Velocity marquee',
        'Endless type that speeds up, reverses and skews with your scroll.',
        ['useAnimationFrame', 'useVelocity', 'wrap'],
      ),
      sst(
        'orbits',
        'orbit',
        'Orbits',
        'Planets swing behind the sun; hover to slow time to a crawl.',
        ['useAnimationFrame', 'useSpring'],
      ),
    ],
  },
];

for (const group of groups)
  for (const it of group.items) it.zoom = zooms[it.name];

export const total = groups.reduce((n, g) => n + g.items.length, 0);

import type { DefaultTheme } from 'vitepress';

/**
 * Sidebar for the docs. Kept in its own file so content authors can edit it
 * without touching the rest of the site config.
 */
export const sidebar: DefaultTheme.SidebarItem[] = [
  {
    text: 'Get started',
    items: [
      { text: 'Installation', link: '/docs/' },
      { text: 'Quick start', link: '/docs/quick-start' },
    ],
  },
  {
    text: 'Animation',
    items: [{ text: 'Animation', link: '/docs/animation' }],
  },
  {
    text: 'Components',
    items: [{ text: 'Motion component', link: '/docs/motion-component' }],
  },
];

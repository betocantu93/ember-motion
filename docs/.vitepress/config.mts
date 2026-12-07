import { defineConfig } from 'vitepress';
import { sidebar } from './sidebar';

export default defineConfig({
  title: 'ember-motion',
  description:
    'Production-grade animations for Ember. Declarative components, gestures, layout and scroll animations, powered by the Motion engine.',
  lang: 'en-US',
  cleanUrls: true,
  appearance: true,
  lastUpdated: false,

  head: [
    ['link', { rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' }],
    ['meta', { name: 'theme-color', content: '#ff5a1f' }],
  ],

  markdown: {
    theme: { light: 'vitesse-light', dark: 'vesper' },
    // Shiki ships Glimmer grammars; make the short fence names resolve to them.
    languages: ['glimmer-js', 'glimmer-ts', 'handlebars'],
    languageAlias: {
      gjs: 'glimmer-js',
      gts: 'glimmer-ts',
      hbs: 'handlebars',
    },
  },

  themeConfig: {
    logo: { src: '/logo.svg', alt: 'ember-motion' },
    siteTitle: 'ember-motion',

    nav: [
      { text: 'Guide', link: '/docs/', activeMatch: '^/docs/(?!quick-start)' },
      { text: 'Quick start', link: '/docs/quick-start' },
    ],

    sidebar,

    search: { provider: 'local' },

    socialLinks: [{ icon: 'github', link: 'https://github.com/' }],

    outline: { level: [2, 3] },

    footer: {
      message: 'Unofficial Ember port of Motion. MIT Licensed.',
    },
  },
});

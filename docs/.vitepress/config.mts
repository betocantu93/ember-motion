import { defineConfig } from 'vitepress';
import { sidebar, examplesSidebar } from './sidebar';

export default defineConfig({
  title: 'ember-motion',
  description:
    'Production-grade animations for Ember. Declarative components, gestures, layout and scroll animations, powered by the Motion engine.',
  lang: 'en-US',
  // DOCS_BASE builds a copy for hosting under an unknown sub-path (see
  // scripts/relative-docs.mjs); that copy keeps `.html` links so reloads work
  // on static hosts without rewrites.
  base: process.env.DOCS_BASE ?? '/',
  cleanUrls: !process.env.DOCS_BASE,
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
    // Glimmer's `{{...}}` in inline code would otherwise be compiled as a Vue
    // interpolation (fenced blocks are already escaped).
    config(md) {
      const render = md.renderer.rules.code_inline!;
      md.renderer.rules.code_inline = (...args) =>
        render(...args).replace('<code', '<code v-pre');
    },
  },

  themeConfig: {
    logo: { src: '/logo.svg', alt: 'ember-motion' },
    siteTitle: 'ember-motion',

    nav: [
      {
        text: 'Guide',
        link: '/docs/',
        activeMatch: '^/docs/(?!quick-start|examples)',
      },
      { text: 'Quick start', link: '/docs/quick-start' },
      {
        text: 'Examples',
        link: '/docs/examples/',
        activeMatch: '^/docs/examples/',
      },
    ],

    sidebar: { '/docs/examples/': examplesSidebar, '/docs/': sidebar },

    search: { provider: 'local' },

    socialLinks: [{ icon: 'github', link: 'https://github.com/' }],

    outline: { level: [2, 3] },

    footer: {
      message: 'Unofficial Ember port of Motion. MIT Licensed.',
    },
  },
});

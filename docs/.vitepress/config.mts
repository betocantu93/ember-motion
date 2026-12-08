import { defineConfig } from 'vitepress';
import { sidebar, examplesSidebar } from './sidebar';

const base = process.env.DOCS_BASE ?? '/';
// Social cards need absolute URLs: point them at the published site.
const siteUrl = 'https://betocantu93.github.io/ember-motion/';

export default defineConfig({
  title: 'ember-motion',
  description:
    'Production-grade animations for Ember. Declarative components, gestures, layout and scroll animations, powered by the Motion engine.',
  lang: 'en-US',
  // DOCS_BASE serves the site under a sub-path (GitHub Pages: /ember-motion/). DOCS_PORTABLE builds a copy for a host
  // whose path isn't known in advance (see scripts/relative-docs.mjs): it keeps `.html` links, so a reload works on
  // static hosts without rewrites.
  base,
  cleanUrls: !process.env.DOCS_PORTABLE,
  appearance: true,
  lastUpdated: false,

  head: [
    [
      'link',
      { rel: 'icon', type: 'image/svg+xml', href: `${base}favicon.svg` },
    ],
    ['link', { rel: 'apple-touch-icon', href: `${base}apple-touch-icon.png` }],
    ['meta', { name: 'theme-color', content: '#ff5a1f' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: 'ember-motion' }],
    ['meta', { property: 'og:image', content: `${siteUrl}og.png` }],
    ['meta', { property: 'og:image:width', content: '1200' }],
    ['meta', { property: 'og:image:height', content: '630' }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ['meta', { name: 'twitter:image', content: `${siteUrl}og.png` }],
  ],

  // Per-page title, description and URL for link previews.
  transformHead({ pageData, siteData }) {
    const title =
      pageData.frontmatter.layout === 'home'
        ? `ember-motion: ${pageData.title}`
        : `${pageData.title} | ember-motion`;
    const description = pageData.description || siteData.description;
    const path = pageData.relativePath
      .replace(/(^|\/)index\.md$/, '$1')
      .replace(/\.md$/, '');
    return [
      ['meta', { property: 'og:title', content: title }],
      ['meta', { property: 'og:description', content: description }],
      ['meta', { property: 'og:url', content: siteUrl + path }],
      ['meta', { name: 'twitter:title', content: title }],
      ['meta', { name: 'twitter:description', content: description }],
    ];
  },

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

    socialLinks: [
      { icon: 'github', link: 'https://github.com/betocantu93/ember-motion' },
    ],

    outline: { level: [2, 3] },

    footer: {
      message: 'Unofficial Ember port of Motion. MIT Licensed.',
    },
  },
});

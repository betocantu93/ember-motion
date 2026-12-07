/**
 * Builds the docs' live Ember examples (docs/demos) into an ES module the
 * VitePress site loads in the browser: docs/public/demos/demos.js.
 */
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import { extensions, ember } from '@embroider/vite';
import { babel } from '@rollup/plugin-babel';

export default defineConfig({
  resolve: {
    alias: [
      {
        find: /^ember-motion$/,
        replacement: fileURLToPath(new URL('./src/index.ts', import.meta.url)),
      },
    ],
  },
  define: { 'process.env.NODE_ENV': JSON.stringify('production') },
  plugins: [ember(), babel({ babelHelpers: 'inline', extensions })],
  build: {
    outDir: 'docs/public/demos',
    emptyOutDir: true,
    minify: true,
    lib: {
      entry: fileURLToPath(new URL('./docs/demos/index.ts', import.meta.url)),
      formats: ['es'],
      fileName: () => 'demos.js',
    },
    rollupOptions: {
      // ember() adds index.html (the demo app) as an input; build only the demos.
      input: { demos: fileURLToPath(new URL('./docs/demos/index.ts', import.meta.url)) },
    },
  },
});

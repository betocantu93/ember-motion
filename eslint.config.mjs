/**
 * Debugging:
 *   https://eslint.org/docs/latest/use/configure/debug
 *  ----------------------------------------------------
 *
 *   Print a file's calculated configuration
 *
 *     npx eslint --print-config path/to/file.js
 *
 *   Inspecting the config
 *
 *     npx eslint --inspect-config
 *
 */
import babelParser from '@babel/eslint-parser';
import js from '@eslint/js';
import { defineConfig, globalIgnores } from 'eslint/config';
import prettier from 'eslint-config-prettier';
import emberTemplateLintMigration from 'eslint-plugin-ember/configs/template-lint-migration';
import ember from 'eslint-plugin-ember/recommended';
import { importX } from 'eslint-plugin-import-x';
import n from 'eslint-plugin-n';
import globals from 'globals';
import ts from 'typescript-eslint';

const esmParserOptions = {
  ecmaFeatures: { modules: true },
  ecmaVersion: 'latest',
};

const tsParserOptions = {
  projectService: true,
  tsconfigRootDir: import.meta.dirname,
};

export default defineConfig([
  globalIgnores([
    'dist/',
    'dist-*/',
    'declarations/',
    'coverage/',
    '!**/.*',
    // Agent worktrees, docs build output and caches.
    '.claude/',
    'docs/.vitepress/cache/',
    'docs/.vitepress/dist/',
    'docs/.vitepress/dist-portable/',
    'docs/public/demos/',
    'docs/node_modules/',
    'docs/demos/.only-*',
  ]),
  js.configs.recommended,
  prettier,
  ember.configs.base,
  ember.configs.gjs,
  ember.configs.gts,
  ...emberTemplateLintMigration,
  /**
   * https://eslint.org/docs/latest/use/configure/configuration-files#configuring-linter-options
   */
  {
    linterOptions: {
      reportUnusedDisableDirectives: 'error',
    },
  },
  {
    files: ['**/*.js'],
    languageOptions: {
      parser: babelParser,
    },
  },
  {
    files: ['**/*.{js,gjs}'],
    languageOptions: {
      parserOptions: esmParserOptions,
      globals: {
        ...globals.browser,
      },
    },
  },
  {
    files: ['**/*.{ts,gts}'],
    languageOptions: {
      parser: ember.parser,
      parserOptions: tsParserOptions,
      globals: {
        ...globals.browser,
      },
    },
    extends: [
      ...ts.configs.recommendedTypeChecked,
      // https://github.com/ember-cli/ember-addon-blueprint/issues/119
      {
        ...ts.configs.eslintRecommended,
        files: undefined,
      },
      ember.configs.gts,
    ],
    rules: {
      // `const { omitted, ...rest } = props` drops keys; a leading `_` marks
      // a binding that's kept on purpose (e.g. a modifier argument read only
      // so the modifier re-runs when it changes).
      '@typescript-eslint/no-unused-vars': [
        'error',
        {
          ignoreRestSiblings: true,
          argsIgnorePattern: '^_',
          varsIgnorePattern: '^_',
          destructuredArrayIgnorePattern: '^_',
        },
      ],
    },
  },
  {
    files: ['src/**/*'],
    plugins: {
      'import-x': importX,
    },
    rules: {
      // require relative imports use full extensions
      'import-x/extensions': ['error', 'always', { ignorePackages: true }],
    },
  },
  /**
   * CJS node files
   */
  {
    files: ['**/*.cjs'],
    plugins: {
      n,
    },

    languageOptions: {
      sourceType: 'script',
      ecmaVersion: 'latest',
      globals: {
        ...globals.node,
      },
    },
  },
  /**
   * ESM node files
   */
  {
    files: ['**/*.mjs'],
    plugins: {
      n,
    },

    languageOptions: {
      sourceType: 'module',
      ecmaVersion: 'latest',
      parserOptions: esmParserOptions,
      globals: {
        ...globals.node,
      },
    },
  },
  /**
   * Docs demos and the VitePress theme aren't covered by a tsconfig, so lint
   * them without type information.
   */
  {
    files: ['docs/**/*.{ts,gts}'],
    extends: [ts.configs.disableTypeChecked],
    languageOptions: {
      parserOptions: { projectService: false, project: null },
    },
  },
  {
    files: ['docs/demos/**/*'],
    rules: {
      // Demos are self-contained teaching examples: small inline styles
      // keep each one readable in a single file.
      'ember/template-no-inline-styles': 'off',
      // Each demo ships its own scoped <style> block, and binds computed
      // style strings, so it can be read and copied as one file.
      'ember/template-no-forbidden-elements': 'off',
      'ember/template-style-concatenation': 'off',
      // Drag handles and press gestures must start on pointerdown.
      'ember/template-no-pointer-down-event-binding': 'off',
      // The rule only knows plain HTML tags: it reports <motion.span>,
      // <motion.svg> internals and decorative <i> children of switches,
      // tabs and role="img" figures as semantic, though they render as
      // plain spans, divs and SVG shapes.
      'ember/template-require-presentational-children': 'off',
    },
  },
  /**
   * Tests ported from framer-motion and motion-v keep their upstream shape:
   * they lay out fixtures with inline styles, drive the run loop, pass
   * handlers straight to elements (onClick on a div, onPointerDown to start
   * drag controls) and stub globals they restore afterwards.
   */
  {
    files: ['tests/ported/**/*'],
    rules: {
      'ember/template-no-inline-styles': 'off',
      'ember/template-style-concatenation': 'off',
      'ember/template-no-invalid-interactive': 'off',
      'ember/template-no-pointer-down-event-binding': 'off',
      '@typescript-eslint/unbound-method': 'off',
      'ember/no-runloop': 'off',
      'ember/template-no-passed-in-event-handlers': 'off',
      '@typescript-eslint/no-this-alias': 'off',
      '@typescript-eslint/no-unsafe-member-access': 'off',
      '@typescript-eslint/no-unsafe-call': 'off',
      '@typescript-eslint/no-unsafe-assignment': 'off',
      '@typescript-eslint/no-unsafe-argument': 'off',
      '@typescript-eslint/no-unsafe-return': 'off',
      '@typescript-eslint/no-explicit-any': 'off',
    },
  },
  {
    // Code passed to page.evaluate() runs in the browser.
    files: ['scripts/**/*.mjs'],
    languageOptions: { globals: { ...globals.browser } },
  },
]);

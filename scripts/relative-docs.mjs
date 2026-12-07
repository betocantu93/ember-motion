#!/usr/bin/env node
// Make a docs build portable to any sub-path (e.g. a preview host that serves
// the site under a prefix you don't control).
//
//   DOCS_BASE=/__EMBASE__/ pnpm vitepress build docs --outDir <dir>
//   node scripts/relative-docs.mjs <dir>
//
// VitePress bakes `base` into HTML, CSS and JS. Built with a placeholder base,
// this rewrites HTML/CSS references to relative paths and makes the client
// resolve the real base at runtime from the page's own location.
import { readdirSync, readFileSync, writeFileSync, statSync } from 'node:fs';
import { join, relative, dirname, sep } from 'node:path';

const PLACEHOLDER = '/__EMBASE__/';
const root = process.argv[2];
if (!root) {
  console.error('usage: relative-docs.mjs <built docs dir>');
  process.exit(1);
}

function* walk(dir) {
  for (const name of readdirSync(dir)) {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) yield* walk(path);
    else yield path;
  }
}

/** `./` or `../../` from this file's folder back to the site root. */
function toRoot(file) {
  const depth = relative(root, dirname(file)).split(sep).filter(Boolean).length;
  return depth === 0 ? './' : '../'.repeat(depth);
}

const runtimeBase = 'window.__EMBASE__';
let changed = 0;

for (const file of walk(root)) {
  if (!/\.(html|css|js)$/.test(file)) continue;
  let text = readFileSync(file, 'utf8');
  if (!text.includes(PLACEHOLDER)) continue;
  const rel = toRoot(file);

  if (file.endsWith('.html')) {
    // Site data is read by the router: give it the base the page is served at.
    text = text.replace(
      /(window\.__VP_SITE_DATA__=JSON\.parse\("(?:[^"\\]|\\.)*"\);?)/,
      `$1window.__VP_SITE_DATA__.base=${runtimeBase};`,
    );
    text = text.replaceAll(PLACEHOLDER, rel);
    // Must run before any module script: resolve the site root from here.
    text = text.replace(
      '<head>',
      `<head>\n    <script>window.__EMBASE__=new URL(${JSON.stringify(rel)},location.href).pathname</script>`,
    );
  } else if (file.endsWith('.css')) {
    text = text.replaceAll(PLACEHOLDER, rel);
  } else if (/@localSearchIndex/.test(file)) {
    // A single-quoted JSON string: swap the placeholder once it's evaluated.
    text = text
      .replace(/^const (\w+)='/, "const $1=('")
      .replace(
        /';export\{/,
        `').replaceAll(${JSON.stringify(PLACEHOLDER)},${runtimeBase});export{`,
      );
  } else {
    text = text.replaceAll(`"${PLACEHOLDER}"`, runtimeBase);
    text = text.replaceAll(`"${PLACEHOLDER}`, `${runtimeBase}+"`);
  }

  if (
    /\.js$/.test(file) &&
    !/@localSearchIndex/.test(file) &&
    text.includes(PLACEHOLDER)
  ) {
    throw new Error(`unhandled base reference left in ${file}`);
  }
  writeFileSync(file, text);
  changed++;
}

console.log(`relative-docs: rewrote ${changed} files under ${root}`);

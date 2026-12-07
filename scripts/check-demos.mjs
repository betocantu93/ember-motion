#!/usr/bin/env node
/**
 * Builds the docs' live examples and mounts every one of them in headless
 * Chrome, failing on any error. Optionally saves a screenshot of each.
 *
 *   node scripts/check-demos.mjs [--out dir] [--shots dir] [--filter prefix] [--wait ms]
 *     [--interact file.mjs]  (exports async (page, name) => {}; throw to fail)
 *     [--no-build x]
 *     [--only folder]  (bundle just docs/demos/<folder>; use with --out so
 *                       parallel runs don't overwrite each other)
 */
import { createServer } from 'node:http';
import { readFile, mkdir, writeFile, rm } from 'node:fs/promises';
import { execFileSync } from 'node:child_process';
import { join, extname, resolve } from 'node:path';
import { createRequire } from 'node:module';

const args = Object.fromEntries(
  process.argv.slice(2).reduce((acc, arg, i, all) => {
    if (arg.startsWith('--')) acc.push([arg.slice(2), all[i + 1]]);
    return acc;
  }, []),
);
const root = resolve(import.meta.dirname, '..');
const out = resolve(args.out ?? join(root, 'docs/public/demos'));
const wait = Number(args.wait ?? 1200);

if (args['no-build'] === undefined) {
  let entry;
  if (args.only) {
    const folder = args.only.replace(/^\/+|\/+$/g, '');
    if (!/^[\w/-]+$/.test(folder))
      throw new Error(`--only: bad folder ${folder}`);
    entry = join(
      root,
      'docs/demos',
      `.only-${folder.replaceAll('/', '--')}.ts`,
    );
    await writeFile(
      entry,
      `import { registry } from './registry.ts';\n` +
        `export const { names, mount } = registry(\n` +
        `  import.meta.glob('./${folder}/**/*.gts', { eager: true }),\n` +
        `);\n`,
    );
  }
  try {
    execFileSync(
      'npx',
      [
        'vite',
        'build',
        '--config',
        'vite.demos.config.mjs',
        '--outDir',
        out,
        '--logLevel',
        'error',
      ],
      {
        cwd: root,
        stdio: 'inherit',
        env: entry ? { ...process.env, DEMOS_ENTRY: entry } : process.env,
      },
    );
  } finally {
    if (entry) await rm(entry, { force: true });
  }
}

const theme = join(root, 'docs/.vitepress/theme');
const page = `<!doctype html><html><head><meta charset="utf-8">
<link rel="stylesheet" href="/theme/custom.css"><link rel="stylesheet" href="/theme/demo.css">
<style>body{margin:0;padding:24px;background:#fffdfa;font-family:system-ui}
.demo-stage{min-height:320px;border:1px solid #eee;border-radius:16px;display:flex;align-items:center;justify-content:center;padding:24px}</style>
</head><body><div class="demo-stage"><div class="demo-stage-inner" id="host"></div></div>
<script type="module">
  import * as demos from '/demos/demos.js';
  window.__demos = demos;
  window.__ready = true;
</script></body></html>`;

const types = {
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.html': 'text/html',
};
const server = createServer(async (req, res) => {
  const url = req.url.split('?')[0];
  try {
    let body;
    if (url === '/' || url === '/index.html') body = page;
    else if (url.startsWith('/demos/'))
      body = await readFile(join(out, url.slice(7)));
    else if (url.startsWith('/theme/'))
      body = await readFile(join(theme, url.slice(7)));
    else throw new Error('404');
    res.writeHead(200, { 'content-type': types[extname(url)] ?? 'text/html' });
    res.end(body);
  } catch {
    res.writeHead(404);
    res.end();
  }
});
await new Promise((r) => server.listen(0, r));
const port = server.address().port;

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const browser = await chromium.launch();
const failures = [];
const interact = args.interact
  ? (await import(resolve(process.cwd(), args.interact))).default
  : undefined;
let names = [];

try {
  const probe = await browser.newPage();
  await probe.goto(`http://localhost:${port}/`);
  await probe.waitForFunction(() => window.__ready);
  names = (await probe.evaluate(() => window.__demos.names)).filter(
    (n) => !args.filter || n.startsWith(args.filter),
  );
  await probe.close();
  if (args.shots) await mkdir(args.shots, { recursive: true });

  for (const name of names) {
    const page = await browser.newPage({
      viewport: { width: 760, height: 480 },
    });
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    page.on('console', (m) => m.type() === 'error' && errors.push(m.text()));
    await page.goto(`http://localhost:${port}/`);
    await page.waitForFunction(() => window.__ready);
    await page.evaluate(
      (n) => window.__demos.mount(document.getElementById('host'), n),
      name,
    );
    await page.waitForTimeout(wait);
    if (interact) {
      try {
        await interact(page, name);
      } catch (e) {
        errors.push(`interaction: ${e.message}`);
      }
    }
    const empty = await page.evaluate(
      () => !document.getElementById('host').children.length,
    );
    if (empty) errors.push('rendered nothing');
    if (args.shots)
      await page.screenshot({
        path: join(args.shots, `${name.replaceAll('/', '__')}.png`),
      });
    console.log(
      `${errors.length ? 'FAIL' : 'ok  '} ${name}${errors.length ? `: ${errors.join(' | ')}` : ''}`,
    );
    if (errors.length) failures.push(name);
    await page.close();
  }
} finally {
  await browser.close();
  server.close();
}

console.log(
  `\n${names.length - failures.length}/${names.length} demos mounted without errors.`,
);
process.exit(failures.length ? 1 : 0);

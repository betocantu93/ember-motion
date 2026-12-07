---
title: Installation
description: Install ember-motion in a Vite/Embroider or classic Ember app, set up Glint types, and check the requirements.
---

# Installation

ember-motion is a v2 Ember addon published on npm. Install it with your package manager:

::: code-group

```sh [pnpm]
pnpm add ember-motion
```

```sh [npm]
npm install ember-motion
```

```sh [yarn]
yarn add ember-motion
```

:::

That's it: there's no config, no initializer and no CSS to import. Import what you need and start animating:

```gjs
import { motion } from 'ember-motion';

<template>
  <motion.div @animate={{hash opacity=1}} />
</template>
```

`motion`, `motion-dom` and `motion-utils` are installed as dependencies of ember-motion, at the versions it was built against. You don't need to install `motion` yourself; everything it exports (`animate`, `scroll`, `stagger` …) is re-exported from `ember-motion`.

## Requirements

| Requirement      | Version                                                                 |
| ---------------- | ----------------------------------------------------------------------- |
| `ember-source`   | 6.4 or newer                                                             |
| Template format  | `.gjs` / `.gts` (template tag) for `<motion.*>` components              |
| Build            | Vite with Embroider, Embroider + webpack, or classic with `ember-auto-import` v2 |
| Browsers         | Any browser Ember supports                                               |

### Template keywords on Ember before 7.1

The examples in these docs use `hash`, `array`, `fn`, `on`, `eq` and the other template keywords that Ember 7.1 and newer provide in `.gjs`/`.gts` files without an import. On Ember 6.4 to 7.0, import the ones a template uses:

```gjs
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
```

`eq`, `not`, `and`, `or`, `gt` and the other comparisons arrived as keywords in 7.1 too; before that they come from an addon such as `ember-truth-helpers`, or a small function of your own.

## Vite and Embroider apps

Apps built with `@embroider/vite` (the default for new apps from `ember-cli` 6.x) or Embroider with webpack consume v2 addons directly. Install the package and import from `'ember-motion'`; nothing else is required. Your bundler tree-shakes the parts you don't use.

## Classic apps

Classic (`ember-cli` broccoli) builds load v2 addons through [`ember-auto-import`](https://github.com/embroider-build/ember-auto-import) v2, which every app generated in recent years already has. Check `package.json` for `"ember-auto-import": "^2.x"`, then install ember-motion as above.

### Using ember-motion from `.hbs` templates

The `<motion.div>` syntax is a property lookup on an imported value, so it needs template tag (`.gjs`/`.gts`) components. If part of your app still uses loose-mode `.hbs` templates, you can either:

- Write the animated pieces as small `.gjs` components and invoke them from your `.hbs` templates (recommended), or
- Re-export the generic `<Motion>` component and the `{{motion}}` modifier from your app so the resolver can find them:

```js
// app/components/motion.js
export { Motion as default } from 'ember-motion';
```

```js
// app/modifiers/motion.js
export { motion as default } from 'ember-motion';
```

```hbs
<Motion @tag="li" @animate={{hash opacity=1}} />
<div {{motion animate=(hash x=100)}}></div>
```

## TypeScript and Glint

ember-motion ships its own type declarations. In `.gts` files every component, the modifier and all of their arguments are fully typed with no setup.

For loose-mode templates, ember-motion provides a Glint template registry you can merge into your app's:

```ts
// types/glint.d.ts
import '@glint/environment-ember-loose';
import type EmberMotionRegistry from 'ember-motion/template-registry';

declare module '@glint/environment-ember-loose/registry' {
  export default interface Registry extends EmberMotionRegistry {}
}
```

See [TypeScript & Glint](/docs/typescript) for typing variants, transitions and refs.

## Next steps

Take the [quick start](/docs/quick-start) for a tour of the main features, or read [Coming from React or Vue](/docs/coming-from-react) if you already know Motion.

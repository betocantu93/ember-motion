# ember-motion

Production-grade animations for Ember, powered by [Motion](https://motion.dev).

ember-motion is an unofficial Ember port of Motion (formerly Framer Motion). It
runs on Motion's own engine (`motion-dom`): the same springs, hardware-accelerated
animations, gestures, layout projection and scroll tracking that power Motion for
React and Vue. ember-motion adds the Ember layer: Glimmer components, a modifier,
and Ember-shaped equivalents of Motion's hooks.

```gjs
import { hash } from '@ember/helper';
import { motion, AnimatePresence } from 'ember-motion';

<template>
  <AnimatePresence>
    {{#if @isOpen}}
      <motion.div
        class="panel"
        @initial={{hash opacity=0 y=20}}
        @animate={{hash opacity=1 y=0}}
        @exit={{hash opacity=0 scale=0.9}}
        @whileHover={{hash scale=1.02}}
        @transition={{hash type="spring" bounce=0.3}}
      />
    {{/if}}
  </AnimatePresence>
</template>
```

## Features

- `<motion.*>` components and a `{{motion}}` modifier with the full set of Motion
  props: `initial`, `animate`, `exit`, `transition`, `variants`, `whileHover`,
  `whileTap`, `whileFocus`, `whileDrag`, `whileInView`, `drag`, `layout`,
  `layoutId`, `style` with motion values, and every event callback.
- `<AnimatePresence>` exit animations (`mode="sync" | "wait" | "popLayout"`),
  `<LayoutGroup>`, `<MotionConfig>`, `<Reorder>`.
- Layout animations and shared-element (`layoutId`) transitions.
- Motion values and hook equivalents: `useScroll`, `useTransform`, `useSpring`,
  `useInView`, `useAnimate`, `useAnimationControls`, `useDragControls`,
  `useVelocity`, `useTime`, `useReducedMotion`, and more.
- Motion's whole JavaScript API re-exported: `animate`, `scroll`, `inView`,
  `stagger`, `spring`, `transform`, `mix`, `frame`, …

## Compatibility

- Ember.js 5.8 or above (`.gjs`/`.gts` recommended)
- Embroider (Vite) or ember-auto-import v2

## Installation

```sh
pnpm add ember-motion
```

## Documentation

The docs mirror Motion's documentation page for page, with live Ember examples:
run `pnpm docs:dev` and open the printed URL, or see `docs/`.

## Development

```sh
pnpm install
pnpm test            # QUnit in headless Chrome (ported Motion for React & Vue suites)
pnpm lint            # eslint, prettier, glint
pnpm docs:dev        # docs with live examples
pnpm docs:check      # mount every docs example in headless Chrome
```

See [ARCHITECTURE.md](ARCHITECTURE.md) for how Motion's engine is wired into
Glimmer's render cycle.

## Credits

ember-motion is built on [Motion](https://github.com/motiondivision/motion) by
Matt Perry and contributors (MIT). Parts of its runtime and test suite are ported
from Motion for React (framer-motion) and
[Motion for Vue](https://github.com/motiondivision/motion-vue) (MIT).

## License

This project is licensed under the [MIT License](LICENSE.md).

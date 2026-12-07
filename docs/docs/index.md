---
title: Introduction
description: ember-motion is an Ember port of Motion, the animation library. Animate with components and modifiers, add gestures, layout, exit and scroll animations, powered by Motion's engine.
---

# Introduction

ember-motion is an animation library for Ember. It brings [Motion](https://motion.dev) (formerly Framer Motion) to Glimmer components: describe what an element should look like, and Motion works out how to get it there with springs, keyframes, gestures, layout and scroll animations.

<EmberDemo name="index/hero" title="Hello, ember-motion" height="300px">

<<< @/demos/index/hero.gts

</EmberDemo>

## Why ember-motion?

Animation in Ember has usually meant CSS transitions, hand-rolled `requestAnimationFrame` loops, or wiring an imperative library into a modifier. ember-motion gives you a declarative API instead, the same one millions of React and Vue developers already use:

- **Declarative.** Pass the values you want to `@animate`. When they change, the element animates to them. No timelines to manage.
- **Physical.** Transforms, colours and sizes animate with springs by default, so interruptions feel natural.
- **Complete.** Gestures (hover, press, focus, pan, drag), exit animations, layout and shared-element animations, scroll-linked and scroll-triggered effects, SVG line drawing and variants that orchestrate whole trees.
- **Fast.** Motion's hybrid engine runs on the Web Animations API where it can for 120fps, hardware accelerated animations, and falls back to JavaScript for everything the browser can't do.
- **Ember-shaped.** Components and a modifier with named args, tracked state instead of hooks, works in `.gjs`/`.gts` with full Glint types.

## What it looks like

Make any element animatable with a `motion` component, like `<motion.div>` or `<motion.li>`:

```gjs
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <motion.div
    class="box"
    @initial={{hash opacity=0 scale=0.5}}
    @animate={{hash opacity=1 scale=1}}
    @whileHover={{hash scale=1.1}}
  />
</template>
```

Or keep your markup and add the `{{motion}}` modifier, which takes the same options:

```gjs
<div class="box" {{motion animate=(hash rotate=90)}}></div>
```

## How it relates to Motion

ember-motion is built the same way as Motion for Vue. Motion's framework-agnostic engine (`motion-dom`) does the actual animating; ember-motion supplies Ember's side of things: components, modifiers, autotracking, the render lifecycle and exit animations. That means:

- **The same API.** Every `motion` prop from Motion for React is a named arg here (`@animate`, `@transition`, `@variants`, `@layoutId` …). If you've used Motion before, you already know ember-motion. See [Coming from React or Vue](/docs/coming-from-react) for the full mapping.
- **The same engine.** Animations look and behave identically, because they run on the exact same code.
- **The whole vanilla API.** Everything from the `motion` package (`animate`, `scroll`, `inView`, `stagger`, `spring`, `motionValue` …) is re-exported from `ember-motion`.

ember-motion is an unofficial, community port. It isn't affiliated with or endorsed by the Motion team.

## Credits

Motion is created by Matt Perry and contributors and is released under the [MIT License](https://github.com/motiondivision/motion/blob/main/LICENSE.md), Copyright (c) 2018 Framer B.V. ember-motion depends on Motion's packages and contains code ported from them; each ported file credits its source. If ember-motion is useful to you, consider supporting [Motion](https://motion.dev).

ember-motion is also MIT licensed.

## Next steps

- [Install ember-motion](/docs/installation)
- [Take the quick tour](/docs/quick-start)
- [Coming from React or Vue](/docs/coming-from-react)

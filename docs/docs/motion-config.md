---
title: MotionConfig
description: Set a default transition, reduced motion behaviour, a CSP nonce and more for every motion element inside <MotionConfig>.
---

# MotionConfig

`<MotionConfig>` sets configuration for every motion element inside its block, whether it's a `<motion.*>` component or uses the `{{motion}}` modifier.

<EmberDemo name="motion-config/transition" title="A default transition" height="240px">

<<< @/demos/motion-config/transition.gts

</EmberDemo>

## Usage

Import `MotionConfig` and wrap part of your app (or all of it, in your application template):

```gjs
import { hash } from '@ember/helper';
import { MotionConfig } from 'ember-motion';

<template>
  <MotionConfig @transition={{hash duration=0.3}} @reducedMotion="user">
    {{outlet}}
  </MotionConfig>
</template>
```

`<MotionConfig>` doesn't render an element of its own, so it doesn't affect layout or styling. Configs can be nested; an inner config overrides the args it sets and inherits the rest.

## Transition

`@transition` is the default transition for every element inside. An element's own `@transition`, or a `transition` in the target being animated, takes precedence:

```gjs
<MotionConfig @transition={{hash type="spring" bounce=0.3}}>
  {{! Uses the spring }}
  <motion.div @animate={{hash x=100}} />

  {{! Uses its own tween }}
  <motion.div @animate={{hash x=100}} @transition={{hash duration=1}} />
</MotionConfig>
```

## Reduced motion

`@reducedMotion` controls what happens when animations should respect the user's [reduced motion](https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-reduced-motion) setting.

When motion is reduced, transform and layout animations are disabled: those values jump straight to their targets. Other animations, like `opacity` and `backgroundColor`, still run, so state changes stay visible.

| Value | Behaviour |
| ----- | --------- |
| `"never"` | Animate normally, whatever the device setting. |
| `"user"` | Reduce motion when the device's `prefers-reduced-motion` setting is on. |
| `"always"` | Always reduce motion. Useful for a setting in your own app. |

<EmberDemo name="motion-config/reduced-motion" title="@reducedMotion" height="280px">

<<< @/demos/motion-config/reduced-motion.gts

</EmberDemo>

Without a `@reducedMotion` (or outside any `<MotionConfig>`), ember-motion follows the device setting, as `"user"` does. Note this differs from Motion for React, whose default is `"never"`; set `@reducedMotion="never"` to match it. For finer control, read the setting yourself with [`useReducedMotion`](/docs/use-reduced-motion) and choose different animations. See also the [Accessibility guide](/docs/accessibility).

## Skipping animations

`@skipAnimations` makes every animation inside jump straight to its target, firing callbacks as normal. It's useful in tests and for visual regression screenshots:

```gjs
<MotionConfig @skipAnimations={{this.isTesting}}>
  {{outlet}}
</MotionConfig>
```

See [Testing](/docs/testing) for more approaches.

## Transforming pointer points

`@transformPagePoint` is a function that adjusts pointer coordinates before drag and pan gestures use them. Use it when content is displayed under a CSS transform, like a scaled canvas, so dragging follows the pointer:

```js
// The content is rendered at scale(0.5): double pointer movement.
transformPoint = ({ x, y }) => ({ x: x / 0.5, y: y / 0.5 });
```

```gjs
<MotionConfig @transformPagePoint={{this.transformPoint}}>
  <div style="transform: scale(0.5)">
    <motion.div @drag={{true}} />
  </div>
</MotionConfig>
```

## Content Security Policy

`@nonce` takes a CSP nonce for any `<style>` elements ember-motion injects, matching Motion's `MotionConfig`. ember-motion doesn't inject any today (`<AnimatePresence @mode="popLayout">` positions elements with inline styles), so you only need it for forward compatibility:

```gjs
<MotionConfig @nonce={{this.cspNonce}}>
  {{outlet}}
</MotionConfig>
```

## Args

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@transition` | `Transition` | | Default transition for every element inside. |
| `@reducedMotion` | `"never" \| "user" \| "always"` | Follows the device | How to respect reduced motion. |
| `@skipAnimations` | `boolean` | `false` | Jump every animation straight to its target. |
| `@transformPagePoint` | `({ x, y }) => { x, y }` | | Transform pointer points for drag and pan. |
| `@nonce` | `string` | | CSP nonce for styles ember-motion injects (currently none). |

## Related

- [Transitions](/docs/transitions)
- [`useReducedMotion`](/docs/use-reduced-motion)
- [Accessibility](/docs/accessibility)

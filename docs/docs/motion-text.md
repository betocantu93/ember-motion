---
title: MotionText
description: Render a motion value as text with <MotionText>, updating the DOM on every frame without re-rendering. Build counters, timers and live readouts.
---

# MotionText

`<MotionText>` renders a [motion value](/docs/motion-value) as text. When the value changes, the text node is updated directly, outside Glimmer's render cycle, so it can change every frame without re-rendering your component.

It's ember-motion's equivalent of rendering a motion value as a child in Motion for React (`<motion.span>{count}</motion.span>`).

<EmberDemo name="motion-text/counter" title="Animated counter" height="280px">

<<< @/demos/motion-text/counter.gts

</EmberDemo>

## Usage

Import `MotionText` and pass a motion value as `@value`. It renders a single text node, with no wrapping element, so it can go anywhere text can:

```gjs
import { MotionText } from 'ember-motion';

<template>
  <p>Progress: <MotionText @value={{this.percent}} />%</p>
</template>
```

The value is converted with `String()`. To format it (round a number, add units, pick decimal places), derive a new motion value with [`useTransform`](/docs/use-transform):

```js
count = useMotionValue(0, this);
rounded = useTransform(this.count, (latest) => Math.round(latest));
formatted = useTransform(this.count, (latest) => `$${latest.toFixed(2)}`);
```

### Animating a counter

Animate the motion value itself with [`animate()`](/docs/animate). Every option from [Transitions](/docs/transitions) works, including springs:

```js
import { animate } from 'ember-motion';

run = () => animate(this.count, 100, { type: 'spring', bounce: 0, duration: 2 });
```

### Live values

Any motion value works: one from [`useTime`](/docs/use-time), [`useScroll`](/docs/use-scroll), a drag position from `@style`, or a [`useSpring`](/docs/use-spring):

<EmberDemo name="motion-text/clock" title="useTime" height="240px">

<<< @/demos/motion-text/clock.gts

</EmberDemo>

## MotionText or trackedValue?

[`trackedValue`](/docs/tracked-value) turns a motion value into tracked state. Use it when the value needs to drive template logic (an `{{#if}}`, a class, a component arg) or a getter. For displaying a rapidly changing value, prefer `<MotionText>`: it skips re-rendering entirely.

## Args

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@value` | `MotionValue` | | The motion value to render. Can be swapped for another motion value at any time. |

## Related

- [Motion values](/docs/motion-value)
- [`useTransform`](/docs/use-transform)
- [`trackedValue`](/docs/tracked-value)

---
title: Animation
description: How to animate elements with ember-motion. The @animate arg, enter animations with @initial, keyframes, independent transforms, colours, CSS variables and animation callbacks.
---

# Animation

In ember-motion you don't write animations step by step. You describe the values an element should have, with `@animate`, and Motion animates it there whenever those values change. This page covers what you can animate and the different ways to trigger animations.

<EmberDemo name="animation/animate-prop" title="Animating to new values" height="300px">

<<< @/demos/animation/animate-prop.gts

</EmberDemo>

## Basic animations

Every `motion` component (`<motion.div>`, `<motion.svg>` …) and the [`{{motion}}` modifier](/docs/motion-modifier) accept an `@animate` target. Build it with `hash`:

```gjs
<motion.div @animate={{hash opacity=1 x=100}} />
```

Whenever a value in the target changes, the element animates from its current value to the new one. Because args are autotracked, the target can read tracked state directly; there's nothing to subscribe to:

```gjs
<motion.div @animate={{hash x=(if this.isOpen 200 0)}} />
```

An animation that's interrupted by a new target starts from wherever the element currently is, carrying over its velocity, so changes mid-animation stay smooth.

## Enter animations

When a motion element mounts, it animates from the values in its CSS (or the browser defaults) to `@animate`. Use `@initial` to choose different starting values:

```gjs
<motion.div
  @initial={{hash opacity=0 scale=0.5}}
  @animate={{hash opacity=1 scale=1}}
/>
```

### Disabling the enter animation

Set `@initial={{false}}` to render the element with its `@animate` values straight away. It will still animate whenever `@animate` changes afterwards.

```gjs
<motion.div @initial={{false}} @animate={{hash x=this.x}} />
```

## What can be animated

### Transforms

Unlike CSS, Motion can animate each transform axis independently. These values are combined into the element's `transform`:

| Value | Description |
| ----- | ----------- |
| `x`, `y`, `z` | Translate. Numbers are pixels; strings like `"50%"` or `"2rem"` also work. |
| `scale`, `scaleX`, `scaleY` | Scale. |
| `rotate`, `rotateX`, `rotateY`, `rotateZ` | Rotate. Numbers are degrees. |
| `skew`, `skewX`, `skewY` | Skew. Numbers are degrees. |
| `transformPerspective` | Perspective applied to this element's transform. |

<EmberDemo name="animation/transforms" title="Independent transforms" height="340px">

<<< @/demos/animation/transforms.gts

</EmberDemo>

Because they're independent, a hover gesture can animate `scale` while `@animate` controls `rotate`, without either overwriting the other.

Set the origin with `originX`, `originY` and `originZ` (numbers between `0` and `1`, or a unit like `"20px"`), or with CSS `transform-origin`.

::: tip
Transforms and `opacity` are cheap for the browser to animate. Prefer them to `top`/`left`/`width` where you can, and use [layout animations](/docs/layout-animations) to animate layout properties with transforms.
:::

### Colours and complex values

Motion can animate any CSS value that's a number, a colour, or a string made of them: `backgroundColor`, `color`, `borderRadius`, `boxShadow`, `filter`, `clipPath`, `mask` gradients and so on. Colours animate between any mix of hex, `rgb()`, `hsl()` and named colours.

<EmberDemo name="animation/complex-values" title="Colours, shadows and filters" height="300px">

<<< @/demos/animation/complex-values.gts

</EmberDemo>

Complex strings animate value by value, so both strings need the same shape: for example `"0px 4px 8px -2px rgba(0,0,0,0.5)"` to `"0px 20px 40px -10px rgba(0,0,0,0.8)"`. For `boxShadow` and `filter`, include every function you'll animate in both values (use `blur(0px)` rather than leaving it out).

### Value type conversion

Most values can animate between different units: `x` from `0` to `"calc(100% - 50px)"`, `width` from `"100px"` to `"50%"`, or `height` from `0` to `"auto"`.

```gjs
<motion.div
  style="overflow: hidden"
  @initial={{hash height=0}}
  @animate={{hash height="auto"}}
/>
```

`display` and `visibility` can't animate, but they can be set at the start or end of an animation with [`transitionEnd`](/docs/transitions#transitionend).

### CSS variables

CSS custom properties can be animated too. Their names aren't valid `hash` keys, so build the target in JavaScript:

<EmberDemo name="animation/css-variables" title="Animating a CSS variable" height="240px">

<<< @/demos/animation/css-variables.gts

</EmberDemo>

Animating a CSS variable re-styles every element that uses it, which triggers style recalculation on each frame. That's fine for a handful of elements; for many, animate the elements' own values instead.

## Keyframes

Pass an array to animate through a sequence of values:

```gjs
<motion.div @animate={{hash x=(array 0 100 0)}} />
```

By default keyframes are spaced evenly over the animation's duration. Use the `times` option of `@transition` (numbers from `0` to `1`, one per keyframe) to place them yourself:

<EmberDemo name="animation/keyframes" title="Keyframes with times" height="280px">

<<< @/demos/animation/keyframes.gts

</EmberDemo>

### Wildcard keyframes

A `null` keyframe means "the current value". As the first keyframe, it lets an animation start from wherever the element is, which makes keyframes interruptible:

<EmberDemo name="animation/wildcard" title="Wildcard keyframes" height="300px">

<<< @/demos/animation/wildcard.gts

</EmberDemo>

A `null` later in the array repeats the previous keyframe, which is a quick way to hold a value: `(array 0 100 null 0)`.

## Animating on state change

`@animate` reacts to anything tracked, so animating on a state change is a matter of deriving the target from state. The patterns you'll use most:

```gjs
{{! A boolean }}
<motion.div @animate={{hash opacity=(if this.isVisible 1 0)}} />

{{! A value from a getter }}
<motion.div @animate={{this.target}} />

{{! A variant label }}
<motion.div @variants={{this.variants}} @animate={{if this.isOpen "open" "closed"}} />
```

For named states, and for orchestrating children from a parent, see [Variants](/docs/variants). For animations that run while a gesture is active, see [Gestures](/docs/gestures).

## Animation callbacks

Motion calls `@onAnimationStart` when an `@animate` animation starts, and `@onAnimationComplete` when it finishes. Both receive the definition that was animated (the target object or variant label). `@onUpdate` is called on every frame with the latest values.

<EmberDemo name="animation/callbacks" title="onAnimationStart / onAnimationComplete" height="300px">

<<< @/demos/animation/callbacks.gts

</EmberDemo>

```gts
logProgress = (latest: { x: number }) => console.log(latest.x);

<template>
  <motion.div @animate={{hash x=100}} @onUpdate={{this.logProgress}} />
</template>
```

## Setting values without animating

To set a value instantly, give it a transition with `duration=0`, or put it in `@style`. `@style` accepts transforms and motion values as well as regular CSS:

```gjs
<motion.div @style={{hash x=100 opacity=0.5 backgroundColor="#ff5a1f"}} />
```

To animate any value outside of a component, for example in an event handler, use [`animate()`](/docs/animate) or [`useAnimate`](/docs/use-animate).

## Related

- [Transitions](/docs/transitions): springs, easing, duration, repeat and delay.
- [Variants](/docs/variants): named targets and orchestration.
- [motion component](/docs/motion-component): every arg in one place.

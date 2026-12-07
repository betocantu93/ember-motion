---
title: spring & easing
description: Springs, cubic beziers, steps and Motion's named easing functions, plus modifiers to mirror and reverse them, for transitions, animate() and useTransform.
---

# spring & easing functions

An easing function maps an animation's linear progress, from `0` to `1`, to eased progress: slow at the start, overshooting at the end, stepping in jumps. Motion ships a set of named easings, helpers to build your own, and a physics-based `spring`, all re-exported by ember-motion.

```js
import { animate, cubicBezier, spring, steps } from 'ember-motion';

animate(element, { x: 100 }, { ease: cubicBezier(0.65, 0, 0.35, 1) });
animate(element, { x: 100 }, { type: spring, bounce: 0.4 });
```

<EmberDemo name="easing-functions/compare" title="Easings side by side" height="380px">

<<< @/demos/easing-functions/compare.gts

</EmberDemo>

## Where easings are used

- The `ease` option of any [transition](/docs/transitions): in `@transition`, in variants, and in `animate()` options. It accepts a name, a bezier array, or a function.
- Per-segment easing in keyframe animations: `ease: ["easeIn", "easeOut"]`.
- [`useTransform`](/docs/use-transform), [`transform()`](/docs/transform) and `interpolate()`: their `ease` option takes **functions** only, not names.
- [`stagger()`](/docs/stagger)'s `ease`, to distribute delays.

## Named easings

These names can be used as strings in transitions, and are exported as functions for use anywhere a function is needed:

| Name                                   | Character                                               |
| -------------------------------------- | ------------------------------------------------------- |
| `"linear"`                             | Constant speed.                                         |
| `"easeIn"`, `"easeOut"`, `"easeInOut"` | Gentle acceleration and deceleration.                   |
| `"circIn"`, `"circOut"`, `"circInOut"` | Sharper, based on a quarter circle.                     |
| `"backIn"`, `"backOut"`, `"backInOut"` | Pull back before moving, or overshoot before settling.  |
| `"anticipate"`                         | Pulls back, then shoots forward and eases in.           |

```hbs
<motion.div @animate={{hash x=100}} @transition={{hash ease="backOut" duration=0.5}} />
```

```js
import { easeOut, backInOut } from 'ember-motion';

backInOut(0.5); // 0.5
```

## Cubic bezier

A cubic bezier curve is defined by two control points. Pass the four numbers as an array in a transition, or build a function with `cubicBezier`:

```hbs
<motion.div @animate={{hash opacity=1}} @transition={{hash ease=(array 0.17 0.67 0.83 0.67)}} />
```

```js
import { cubicBezier } from 'ember-motion';

const snappy = cubicBezier(0.2, 0.8, 0.2, 1);
animate(element, { y: 0 }, { ease: snappy });
```

Curves from tools like [cubic-bezier.com](https://cubic-bezier.com) and CSS `cubic-bezier()` values can be copied straight across. Bezier easings run natively with the Web Animations API when Motion animates a hardware-accelerated value.

## Steps

`steps(count, direction?)` jumps through a fixed number of discrete steps, like CSS `steps()`. `direction` is `"end"` (default) or `"start"`:

```js
import { steps } from 'ember-motion';

animate('.sprite', { backgroundPositionX: ['0px', '-640px'] }, { ease: steps(8), duration: 0.8, repeat: Infinity });
```

## Modifiers

Easing modifiers take an easing function and return a new one.

- `mirrorEasing(easing)`: plays the easing for the first half and its reverse for the second, turning an `In` easing into an `InOut`.
- `reverseEasing(easing)`: flips it, turning an `In` easing into an `Out`.

```js
import { easeIn, mirrorEasing, reverseEasing } from 'ember-motion';

const myEaseInOut = mirrorEasing(easeIn);
const myEaseOut = reverseEasing(easeIn);
```

They work on any easing function, including your own: `mirrorEasing((p) => p ** 4)`.

## Custom functions

Any function that takes progress from `0` to `1` and returns eased progress is an easing:

```js
const bounceOnce = (p) => (p < 0.8 ? (p / 0.8) ** 2 : 1 - Math.sin((p - 0.8) * 5 * Math.PI) * 0.1);
animate(element, { y: 0 }, { ease: bounceOnce });
```

::: info
When a hardware-accelerated value (like `opacity` or `transform`) runs on the Web Animations API, a custom function is sampled into a CSS `linear()` easing. Very old browsers without `linear()` support fall back to an ease-out curve for those animations.
:::

## spring

`spring` is Motion's spring physics as an animation type. Springs have no fixed curve: they're simulated from stiffness, damping and mass, or from a perceived duration and bounce, and they keep the velocity of whatever was moving before. That's what makes interrupted animations feel continuous.

In `@transition` and variants, write `type="spring"`. In `animate()`, you can also pass the imported function itself:

```js
import { animate, spring } from 'ember-motion';

animate(element, { scale: 1.2 }, { type: spring, visualDuration: 0.4, bounce: 0.3 });
```

The options are the same as for transitions and [`useSpring`](/docs/use-spring): `visualDuration` and `bounce`, or `stiffness`, `damping` and `mass`, plus `velocity`, `restSpeed` and `restDelta`.

### Springs in CSS

`spring(visualDuration, bounce)` returns a generator that stringifies as a CSS duration and `linear()` easing, so the same spring can drive a plain CSS transition:

```js
element.style.transition = `transform ${spring(0.5, 0.2)}`;
// "transform 900ms linear(0, 0.0444, ...)"
```

## Related

- [Transitions](/docs/transitions)
- [`useSpring`](/docs/use-spring)
- [`animate()`](/docs/animate)
- [`transform()` and `mix()`](/docs/transform)

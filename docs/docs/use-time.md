---
title: useTime
description: A motion value that counts the milliseconds since it was created, updated once per animation frame, for perpetual and time-based animations.
---

# useTime

`useTime` returns a motion value that holds the time, in milliseconds, since it was created. It updates once per animation frame until its owner is destroyed.

```js
import { useTime } from 'ember-motion';

time = useTime(this);
```

On its own a clock isn't very visual, but piped through [`useTransform`](/docs/use-transform) it drives animations that run forever, or that are a pure function of time.

<EmberDemo name="use-time/rotate" title="A perpetual rotation" height="260px">

<<< @/demos/use-time/rotate.gts

</EmberDemo>

## Usage

Pass the owner, usually the component. The value starts at `0` on the first frame after it's created.

### Looping with range mapping

Map a slice of time to a slice of output and disable clamping, so the mapping keeps extrapolating past the end of the range:

```js
time = useTime(this);
// 360 degrees every 4 seconds, forever.
rotate = useTransform(this.time, [0, 4000], [0, 360], { clamp: false });
```

### Functions of time

Use the function form of `useTransform` for oscillations and other curves:

```js
time = useTime(this);
y = useTransform(this.time, (t) => Math.sin(t / 300) * 20);
```

### Time and other values

Combine the clock with other motion values. Here the size of a wobble depends on a second motion value, which you could animate on hover:

```js
time = useTime(this);
intensity = useMotionValue(0, this);
wobble = useTransform(() => Math.sin(this.time.get() / 120) * this.intensity.get() * 10);
```

::: tip
`useTime` runs every frame for as long as its owner lives. For animations that should stop, or that have a defined end, prefer a regular `@animate` with a `repeat` transition, or [`useAnimationFrame`](/docs/use-animation-frame) with your own stopping condition.
:::

## Arguments

| Name    | Type     | Description                                   |
| ------- | -------- | --------------------------------------------- |
| `owner` | `object` | A destroyable, usually the component.         |

**Returns** a `MotionValue<number>`.

## Related

- [`useAnimationFrame`](/docs/use-animation-frame)
- [`useTransform`](/docs/use-transform)
- [`frame`](/docs/frame)

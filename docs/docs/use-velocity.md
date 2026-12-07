---
title: useVelocity
description: A motion value that tracks the velocity of another motion value, for effects that react to how fast something is moving.
---

# useVelocity

`useVelocity` creates a motion value that holds the velocity of another, in units per second. It updates every frame while the source is moving, and settles back to `0` when it stops.

```js
import { useVelocity } from 'ember-motion';

x = useMotionValue(0, this);
xVelocity = useVelocity(this.x, this);
```

Velocity is useful for effects that depend on motion rather than position: skewing or stretching something as it moves, blurring fast movement, or tilting a card as it's flung.

<EmberDemo name="use-velocity/skew" title="Skew by velocity" height="280px">

<<< @/demos/use-velocity/skew.gts

</EmberDemo>

## Usage

Pass a numeric motion value and, optionally, an owner. With an owner, the velocity value stops listening when the owner is destroyed.

```js
x = useMotionValue(0, this);
xVelocity = useVelocity(this.x, this);
```

Raw velocity can be large and jumpy, so it's usually mapped into a sensible range with [`useTransform`](/docs/use-transform) and smoothed with [`useSpring`](/docs/use-spring):

```js
skewX = useSpring(useTransform(this.xVelocity, [-2000, 0, 2000], [30, 0, -30]), {
  stiffness: 400,
  damping: 30,
});
```

### Acceleration

The result is itself a motion value, so you can take its velocity again:

```js
xVelocity = useVelocity(this.x, this);
xAcceleration = useVelocity(this.xVelocity, this);
```

### Reading velocity once

If you only need the velocity at a moment in time, such as on drag end, call `getVelocity()` on any motion value instead:

```js
onDragEnd = () => {
  if (Math.abs(this.x.getVelocity()) > 500) this.dismiss();
};
```

## Arguments

| Name    | Type                  | Description                                                      |
| ------- | --------------------- | ---------------------------------------------------------------- |
| `value` | `MotionValue<number>` | The value to measure. Numeric values only.                       |
| `owner` | `object` (optional)   | A destroyable. When it's destroyed, the velocity stops updating. |

**Returns** a `MotionValue<number>`.

## Related

- [Motion values](/docs/motion-value)
- [`useSpring`](/docs/use-spring)
- [Gestures](/docs/gestures)

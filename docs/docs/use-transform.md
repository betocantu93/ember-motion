---
title: useTransform
description: Derive a motion value from others, by mapping between ranges or through a function, to link styles together without re-rendering.
---

# useTransform

`useTransform` creates a motion value derived from other motion values. Whenever an input changes, the output is recomputed, on the next frame and without touching Glimmer.

There are two ways to use it:

```js
import { useTransform } from 'ember-motion';

// Range mapping: as x goes from -200 to 200, opacity goes 0 → 1 → 0.
opacity = useTransform(this.x, [-200, 0, 200], [0, 1, 0]);

// A function: any motion values read inside are tracked.
doubled = useTransform(() => this.x.get() * 2);
```

<EmberDemo name="use-transform/drag" title="Drag to transform" height="300px">

<<< @/demos/use-transform/drag.gts

</EmberDemo>

## Usage

### Range mapping

`useTransform(value, inputRange, outputRange, options?)` maps a numeric motion value from one range to another:

```js
x = useMotionValue(0, this);
rotate = useTransform(this.x, [0, 100], [0, 360]);
```

The input range must be a series of numbers that only increases, or only decreases. The output range must have the same length, and can hold any value Motion can animate, as long as every entry has the same type and format:

- Numbers: `[0, 1]`
- Units: `["0px", "100px"]`, `["0%", "50%"]`
- Colours: `["#ffb224", "rgba(255, 46, 99, 0.5)", "hsl(30, 100%, 60%)"]`
- Complex strings with matching numbers: `["0px 0px 0px rgba(0,0,0,0)", "0px 10px 30px rgba(0,0,0,0.4)"]`

With more than two entries, each segment maps separately. That's how `[-200, 0, 200]` to `[0, 1, 0]` peaks in the middle.

#### Options

| Name    | Type                                      | Default | Description                                                                                                   |
| ------- | ----------------------------------------- | ------- | ------------------------------------------------------------------------------------------------------------- |
| `clamp` | `boolean`                                 | `true`  | Keep the output within the output range. Set to `false` to keep extrapolating beyond the ends of the input.  |
| `ease`  | `EasingFunction \| EasingFunction[]`      | linear  | An easing for the mapping, or one per segment (one fewer than the number of entries in the range).          |
| `mixer` | `(from, to) => (progress) => value`       | -       | A custom function that mixes two output values, for types Motion can't interpolate (or to use a different interpolation). |

```js
import { useTransform, cubicBezier, easeOut } from 'ember-motion';

// Keep spinning past 100px instead of stopping at 360deg.
rotate = useTransform(this.x, [0, 100], [0, 360], { clamp: false });

// Ease into the target, per segment.
scale = useTransform(this.x, [0, 50, 100], [1, 1.5, 1], { ease: [easeOut, cubicBezier(0.6, 0, 0.4, 1)] });
```

Easing functions are listed in [easing functions](/docs/easing-functions). Note the option takes functions, not the string names used in transitions.

### Transform functions

Pass a motion value and a function to compute the output from its latest value:

```js
x = useMotionValue(0, this);
inverted = useTransform(this.x, (latest) => -latest);
label = useTransform(this.x, (latest) => `${Math.round(latest)}px`);
```

The function runs every time the input changes, so keep it cheap and free of side effects.

### Multiple inputs

Pass an array of motion values and the function receives an array of their latest values:

```js
x = useMotionValue(0, this);
y = useMotionValue(0, this);
distance = useTransform([this.x, this.y], ([x, y]) => Math.hypot(x, y));
```

### Derived functions

The shortest form takes only a function. Every motion value whose `get()` is called inside it becomes an input automatically, so you don't need to list them:

```js
x = useMotionValue(0, this);
y = useMotionValue(0, this);
z = useTransform(() => this.x.get() * this.y.get());
```

Inputs are recorded the first time the function runs, when the value is created. So read every input unconditionally: a motion value only read inside an `if` that was false on that first run won't be tracked.

### Chaining

The output of `useTransform` is a motion value like any other, so transforms compose with each other and with [`useSpring`](/docs/use-spring), [`useMotionTemplate`](/docs/use-motion-template) and [`useVelocity`](/docs/use-velocity):

```js
scroll = useScroll(this);
y = useTransform(this.scroll.scrollYProgress, [0, 1], [0, -300]);
smoothY = useSpring(this.y, { stiffness: 200, damping: 40 });
```

::: info
`useTransform` takes no owner: a derived value stops updating when the values it reads are destroyed. Give the source values an owner, as in `useMotionValue(0, this)`.
:::

## Related

- [Motion values](/docs/motion-value)
- [`transform()` and `mix()`](/docs/transform), the same mapping as plain functions
- [`useMotionTemplate`](/docs/use-motion-template)
- [`useScroll`](/docs/use-scroll)

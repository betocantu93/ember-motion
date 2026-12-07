---
title: transform & mix
description: Motion's value-mapping utilities, transform(), interpolate() and mix(), plus progress, clamp, wrap, distance and pipe, as plain functions.
---

# transform & mix

Motion's animation engine is built on a few small mapping utilities, and they're useful on their own: in getters, in event handlers, in canvas drawing code. They're plain functions, with no motion values involved. ember-motion re-exports them from `motion`.

```js
import { transform, mix, clamp, wrap } from 'ember-motion';

transform(50, [0, 100], [0, 1]); // 0.5
mix(0, 10, 0.25); // 2.5
clamp(0, 1, 2); // 1
wrap(0, 3, 4); // 1
```

<EmberDemo name="transform/mapper" title="Mapping one input to several outputs" height="340px">

<<< @/demos/transform/mapper.gts

</EmberDemo>

::: tip
To map a **motion value** rather than a number, use [`useTransform`](/docs/use-transform): it applies the same mapping every time the value changes, without re-rendering.
:::

## transform

`transform()` maps a number from an input range to an output range. Outputs can be numbers, units, colours or complex strings, as long as they all share one format.

### Immediate mapping

Pass the value first to get a result straight away:

```js
transform(0.5, [0, 1], ['#ffb224', '#ff2e63']); // a colour halfway between
```

### Creating a mapper

Leave the value out to get a reusable function. Create it once (in a module or a class field) and call it as often as you like:

```js
const toOpacity = transform([-200, 0, 200], [0, 1, 0]);

toOpacity(-100); // 0.5
toOpacity(0); // 1
```

The ranges can have any number of entries, as long as both are the same length and the input range only increases or only decreases.

### Options

| Name    | Type                                    | Default | Description                                                              |
| ------- | --------------------------------------- | ------- | ------------------------------------------------------------------------ |
| `clamp` | `boolean`                               | `true`  | Keep the output inside the output range.                                 |
| `ease`  | `EasingFunction \| EasingFunction[]`    | linear  | Ease the mapping, or each segment of it.                                 |
| `mixer` | `(from, to) => (progress) => value`     | -       | A custom function to mix between output values.                          |

```js
import { transform, easeInOut } from 'ember-motion';

const toY = transform([0, 1], [0, 300], { ease: easeInOut, clamp: false });
```

## interpolate

`interpolate(input, output, options?)` is the function `transform` uses to build its mappers. It takes the same arguments as the two-range form of `transform()` and returns a mapping function:

```js
import { interpolate } from 'ember-motion';

const toColor = interpolate([0, 100], ['#ffffff', '#000000']);
toColor(50);
```

## mix

`mix(from, to, progress)` returns the value `progress` of the way from `from` to `to`, where `0` is `from` and `1` is `to`:

```js
mix(0, 100, 0.5); // 50
mix(10, 20, 2); // 30, it doesn't clamp
```

Called with only `from` and `to`, it returns a mixer function, which also works for colours, units and complex strings:

```js
const mixColor = mix('#ffb224', '#ff2e63');
mixColor(0.5);

const mixShadow = mix('0px 0px 0px rgba(0,0,0,0)', '0px 8px 24px rgba(0,0,0,0.3)');
mixShadow(0.5);
```

Colours are mixed in linear colour space, so the midpoint of two colours doesn't look muddy.

## Utilities

| Function                     | Returns                                                                             | Example                                   |
| ---------------------------- | ----------------------------------------------------------------------------------- | ----------------------------------------- |
| `progress(from, to, value)`  | How far `value` is from `from` to `to`, as `0` to `1` (unclamped).                  | `progress(0, 200, 50)` → `0.25`           |
| `clamp(min, max, value)`     | `value`, kept between `min` and `max`.                                              | `clamp(0, 1, 2)` → `1`                    |
| `wrap(min, max, value)`      | `value`, wrapped around to stay between `min` (inclusive) and `max` (exclusive).    | `wrap(0, 3, 4)` → `1`                     |
| `distance(a, b)`             | The distance between two numbers.                                                   | `distance(5, -3)` → `8`                   |
| `distance2D(a, b)`           | The distance between two `{ x, y }` points.                                         | `distance2D({x:0,y:0}, {x:3,y:4})` → `5`  |
| `pipe(...fns)`               | A function that passes its input through each function in turn.                    | `pipe(double, addOne)(3)` → `7`           |

`wrap` is handy for carousels and paginated content, where the index should loop around:

```js
next = () => (this.index = wrap(0, this.slides.length, this.index + 1));
```

## Related

- [`useTransform`](/docs/use-transform)
- [Easing functions](/docs/easing-functions)
- [`animate()`](/docs/animate)

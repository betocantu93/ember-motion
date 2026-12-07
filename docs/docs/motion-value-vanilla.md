---
title: motionValue
description: Motion's vanilla motionValue(), with styleEffect() to bind values to an element's styles, and springValue(), mapValue() and transformValue() to derive them, outside components.
---

# motionValue

`motionValue()` is the vanilla constructor behind every [motion value](/docs/motion-value). Use it when you're working outside a component, in a modifier, a service or plain module code, and bind values to elements with `styleEffect()`.

```js
import { motionValue, styleEffect, animate } from 'ember-motion';

const x = motionValue(0);
styleEffect(element, { x });

animate(x, 200);
```

<EmberDemo name="motion-value-vanilla/style-effect" title="Motion values in a modifier" height="300px">

<<< @/demos/motion-value-vanilla/style-effect.gts

</EmberDemo>

## Usage

### Creating values

`motionValue(initial)` creates a value with the same API as one made with [`useMotionValue`](/docs/motion-value): `get()`, `set()`, `jump()`, `getVelocity()`, `on()`, `stop()` and `destroy()`.

```js
const opacity = motionValue(1);
opacity.set(0.5);
```

It has no owner, so destroy it yourself when you're finished, for instance in a modifier's cleanup function. `useMotionValue(initial, owner)` is the same function with destruction tied to an owner.

### Binding to styles

`styleEffect(elementOrSelector, values)` writes motion values to an element's styles. Whenever a value changes, the style is updated on the next frame, batched with every other write. Independent transforms like `x`, `scale` and `rotate` are combined into one `transform`:

```js
const stop = styleEffect(element, {
  x: motionValue(0),
  opacity: motionValue(1),
  '--progress': motionValue(0),
});

stop(); // unbind
```

The vanilla API has siblings for other targets: `attrEffect` writes element attributes, `svgEffect` SVG attributes (including path drawing with `pathLength`), and `propEffect` properties of any object.

```js
import { attrEffect, svgEffect } from 'ember-motion';

attrEffect(slider, { 'aria-valuenow': progress });
svgEffect(circle, { r: radius, pathLength: progress });
```

### Deriving values

The vanilla counterparts of the motion value hooks:

| Vanilla                                 | Component hook                          | Creates a value that…                     |
| --------------------------------------- | --------------------------------------- | ----------------------------------------- |
| `mapValue(value, input, output, opts?)` | [`useTransform`](/docs/use-transform) (range form) | maps between ranges.          |
| `transformValue(() => ...)`             | [`useTransform`](/docs/use-transform) (function form) | is computed from other values. |
| `springValue(source, opts?)`            | [`useSpring`](/docs/use-spring)         | springs to its source.                    |
| `followValue(source, transition?)`      | -                                       | follows its source with any transition.   |

```js
const x = motionValue(0);
const opacity = mapValue(x, [0, 200], [1, 0]);
const smoothX = springValue(x, { stiffness: 300 });
```

### In a modifier

A function-based modifier from [ember-modifier](https://github.com/ember-modifier/ember-modifier) is a good home for motion values that belong to one element: create them when it's inserted, and destroy them in the cleanup. The example above does exactly that. In outline:

```js
import { modifier } from 'ember-modifier';
import { motionValue, springValue, styleEffect } from 'ember-motion';

export const followPointer = modifier((element) => {
  const x = motionValue(0);
  const smoothX = springValue(x);
  const stop = styleEffect(element, { x: smoothX });
  const onMove = (event) => x.set(event.clientX - window.innerWidth / 2);

  window.addEventListener('pointermove', onMove);
  return () => {
    window.removeEventListener('pointermove', onMove);
    stop();
    x.destroy();
    smoothX.destroy();
  };
});
```

### With motion components

Vanilla motion values work anywhere a motion value does, including `@style`. Values shared across components, such as a pointer position tracked by a service, can be created once with `motionValue()` and passed around.

```js
// app/services/pointer.js
import Service from '@ember/service';
import { motionValue } from 'ember-motion';

export default class PointerService extends Service {
  x = motionValue(0);
  y = motionValue(0);

  constructor(owner) {
    super(owner);
    window.addEventListener('pointermove', this.update);
  }

  update = (event) => {
    this.x.set(event.clientX);
    this.y.set(event.clientY);
  };

  willDestroy() {
    super.willDestroy();
    window.removeEventListener('pointermove', this.update);
  }
}
```

## Related

- [Motion values](/docs/motion-value)
- [`animate()`](/docs/animate)
- [`frame`](/docs/frame)

---
title: Motion values
description: Motion values hold animated state outside Glimmer's render cycle, so values can change every frame without re-rendering your components.
---

# Motion values

A motion value is a small observable container for one animating value: a number like `x`, a colour, a string like `"12px"`. Motion uses them internally for every value it animates, and you can create your own to drive styles directly, link values together, or read what an animation is doing.

```js
import { useMotionValue } from 'ember-motion';

x = useMotionValue(0, this);
```

<EmberDemo name="motion-value/drag-readout" title="A motion value" height="340px">

<<< @/demos/motion-value/drag-readout.gts

</EmberDemo>

## Why motion values?

In Ember, changing `@tracked` state re-renders the templates that read it. That is exactly what you want for application state, but it's wasteful for something that changes 60 or 120 times a second, like a drag position or a scroll offset.

Motion values sidestep the render cycle. When you pass one to `@style`, Motion subscribes to it and writes the new value straight to the element's `style` on the next animation frame. Glimmer never sees the change, so nothing re-renders, and many values changing at once still cost a single DOM write per element per frame.

They also compose: you can derive new values from existing ones with [`useTransform`](/docs/use-transform), smooth them with [`useSpring`](/docs/use-spring), or measure their speed with [`useVelocity`](/docs/use-velocity), and the whole chain updates without any templates involved.

## Usage

### Creating a motion value

`useMotionValue(initial, owner)` creates a value with an initial state. Pass the component (or any destroyable) as the second argument and the value is destroyed along with it, which stops any running animation and removes its listeners.

```gjs
import Component from '@glimmer/component';
import { useMotionValue } from 'ember-motion';

export default class Slider extends Component {
  x = useMotionValue(0, this);
  color = useMotionValue('#ff5a1f', this);
}
```

The vanilla `motionValue(initial)` from Motion works too. It's the same thing without the owner, so you destroy it yourself. See [motionValue (vanilla)](/docs/motion-value-vanilla).

::: tip
Unlike React, there are no "rules of hooks" here. Create motion values wherever it's convenient: class fields, the constructor, a service, or a plain module. Class fields are the usual choice because they run once per component instance.
:::

### Rendering it with `@style`

Pass motion values to `@style` on a `motion` component (or `style=` on the `{{motion}}` modifier). Any style key works, including Motion's independent transforms like `x`, `scale` and `rotate`:

```gjs
<template>
  <motion.div class="box" @style={{hash x=this.x opacity=this.opacity}} />
</template>
```

Plain values can be mixed in with motion values in the same object. When a motion value changes, only its own style is rewritten.

If a value in `@style` is also animated by `@animate`, or by a gesture such as `@drag`, Motion animates that motion value, so your copy always reflects what's on screen. That's how the example above reads the drag position: `@drag="x"` moves the box by setting the same `x` value passed in `@style`.

### Reading and writing

| Method                    | Description                                                                                   |
| ------------------------- | --------------------------------------------------------------------------------------------- |
| `get()`                   | The latest value.                                                                             |
| `set(value)`              | Set a new value. If an animation is running on it, the animation keeps going from this value. |
| `jump(value)`             | Set a new value and stop any animation, resetting velocity to `0`.                            |
| `getVelocity()`           | The current velocity per second. Only numbers (and numeric strings) have a velocity.          |
| `isAnimating()`           | Whether an animation is running on the value.                                                 |
| `stop()`                  | Stop the active animation.                                                                    |
| `on(event, callback)`     | Subscribe to an event. Returns a function that unsubscribes.                                  |
| `destroy()`               | Stop animations and remove every subscriber.                                                  |

```js
this.x.set(100);
this.x.get(); // 100
this.x.jump(0); // stops whatever was animating x
```

To animate a motion value rather than set it, pass it to [`animate`](/docs/animate):

```js
import { animate } from 'ember-motion';

animate(this.x, 0, { type: 'spring', bounce: 0.4 });
```

### Events

`on()` accepts these events:

| Event                | Fires when                                                     |
| -------------------- | -------------------------------------------------------------- |
| `"change"`           | The value changes. Receives the latest value.                  |
| `"animationStart"`   | An animation starts on the value.                              |
| `"animationComplete"`| An animation finishes.                                         |
| `"animationCancel"`  | An animation is stopped before finishing.                      |
| `"destroy"`          | The value is destroyed.                                        |

In a component, prefer [`useMotionValueEvent`](/docs/use-motion-value-event): it removes the listener when the component is destroyed.

### Rendering a value as text

To show a motion value's number in the page, render it with [`<MotionText>`](/docs/motion-text). It updates its text node directly, so a counter can tick every frame without re-rendering the template around it:

```gjs
import { MotionText } from 'ember-motion';

<template>
  x = <MotionText @value={{this.rounded}} />px
</template>
```

If you need the value in tracked state instead, for a conditional or a getter, see [`trackedValue`](/docs/tracked-value).

### Composing values

Motion values are built to be chained. One input can drive any number of outputs:

<EmberDemo name="motion-value/compose" title="One value, many styles" height="300px">

<<< @/demos/motion-value/compose.gts

</EmberDemo>

The building blocks are:

- [`useTransform`](/docs/use-transform): map a value from one range to another, or through a function.
- [`useMotionTemplate`](/docs/use-motion-template): combine values into a string, like a `filter` or `box-shadow`.
- [`useSpring`](/docs/use-spring): follow another value with a spring.
- [`useVelocity`](/docs/use-velocity): the velocity of another value, as a value.
- [`useTime`](/docs/use-time): a value that counts up every frame.
- [`useScroll`](/docs/use-scroll): scroll position and progress as values.

## Related

- [`useMotionValueEvent`](/docs/use-motion-value-event)
- [`trackedValue`](/docs/tracked-value)
- [`<MotionText>`](/docs/motion-text)
- [motionValue in vanilla JavaScript](/docs/motion-value-vanilla)
- [Performance](/docs/performance)

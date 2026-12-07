---
title: frame
description: Motion's frame loop, for batching DOM reads and writes into the right step of each animation frame, avoiding layout thrashing.
---

# frame

Motion runs everything on one animation-frame loop, split into steps. `frame` lets your own code join that loop, so DOM reads happen together before DOM writes, alongside Motion's own work.

```js
import { frame, cancelFrame } from 'ember-motion';

frame.read(() => {
  const { width } = element.getBoundingClientRect();
  frame.render(() => (other.style.width = `${width}px`));
});
```

<EmberDemo name="frame/batching" title="Reading and writing in the right steps" height="240px">

<<< @/demos/frame/batching.gts

</EmberDemo>

## Why batching matters

Reading layout (`offsetHeight`, `getBoundingClientRect()`, `getComputedStyle()`) after writing styles forces the browser to recalculate layout immediately, so it can give you an up-to-date answer. Do that in a loop and you get *layout thrashing*: one synchronous layout per element, often enough to drop frames.

If every read happens first and every write after, the browser lays out once. Motion organises its own work this way, and `frame` exposes the same steps so your code can follow suit:

| Step                | Use it to                                                                    |
| ------------------- | ---------------------------------------------------------------------------- |
| `frame.setup`       | Prepare state before anything else this frame.                              |
| `frame.read`        | Measure the DOM.                                                             |
| `frame.resolveKeyframes` | (Motion internal) Resolve animation keyframes that need measurements.   |
| `frame.preUpdate`   | Run work that must happen before updates.                                    |
| `frame.update`      | Compute new values: animations, physics, motion values.                      |
| `frame.preRender`   | Last chance to adjust values before they're written.                         |
| `frame.render`      | Write to the DOM.                                                            |
| `frame.postRender`  | Run code after this frame's writes, like callbacks that read the result.    |

Steps run in this order on every frame. Callbacks scheduled for a step that's already passed run in the next frame.

## Usage

### Scheduling a callback

Each step is a function that schedules a callback for the next frame. The callback receives the frame's data:

```js
frame.update(({ timestamp, delta }) => {
  position += velocity * (delta / 1000);
});
```

`timestamp` is the time of the frame and `delta` the milliseconds since the previous one; the same object is available as `frameData`.

### Keeping a callback alive

Pass `true` as the second argument to run the callback on every frame until it's cancelled:

```js
const tick = () => { /* ... */ };
frame.update(tick, true);
```

### Cancelling

`cancelFrame(callback)` removes a callback from whichever step it was scheduled in:

```js
cancelFrame(tick);
```

### In Ember

Frame callbacks aren't tied to a component, so cancel kept-alive callbacks when their owner goes away. In a modifier, cancel them in the cleanup function, as the example does. In a component, register a destructor:

```js
import { registerDestructor } from '@ember/destroyable';
import { frame, cancelFrame } from 'ember-motion';

constructor(owner, args) {
  super(owner, args);
  const measure = () => { /* ... */ };
  frame.read(measure, true);
  registerDestructor(this, () => cancelFrame(measure));
}
```

For the common case of a per-frame callback in a component, [`useAnimationFrame`](/docs/use-animation-frame) does this for you.

::: warning
Don't set `@tracked` state from frame callbacks every frame: that schedules a Glimmer re-render per frame. Frame callbacks are for DOM work and motion values.
:::

### Frame loop and the Ember run loop

Motion's frame loop runs on `requestAnimationFrame`, separately from Ember's run loop. Glimmer renders in the run loop, and ember-motion applies its own updates (new motion elements, changed arguments, layout measurements) in the run loop's `afterRender` queue, before the browser paints. See [how it works](/docs/how-it-works).

## Related

- [`useAnimationFrame`](/docs/use-animation-frame)
- [Performance](/docs/performance)
- [How it works](/docs/how-it-works)

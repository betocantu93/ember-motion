---
title: useAnimationFrame
description: Run a callback once per animation frame, in sync with Motion's frame loop, for as long as a component lives.
---

# useAnimationFrame

`useAnimationFrame` runs a callback on every animation frame until its owner is destroyed. The callback receives the time since it started and the time since the previous frame.

```js
import { useAnimationFrame } from 'ember-motion';

useAnimationFrame(this, (time, delta) => {
  // runs every frame
});
```

<EmberDemo name="use-animation-frame/spin" title="Frame-by-frame animation" height="260px">

<<< @/demos/use-animation-frame/spin.gts

</EmberDemo>

## Usage

Call it from the constructor with the owner (usually `this`) and a callback:

```gjs
import Component from '@glimmer/component';
import { createRef, useAnimationFrame } from 'ember-motion';

export default class Wobble extends Component {
  element = createRef();

  constructor(owner, args) {
    super(owner, args);
    useAnimationFrame(this, (time) => {
      if (!this.element.current) return;
      this.element.current.style.transform = `rotate(${Math.sin(time / 200) * 10}deg)`;
    });
  }

  <template><div {{this.element}}>🔔</div></template>
}
```

The callback receives:

| Argument | Description                                                 |
| -------- | ----------------------------------------------------------- |
| `time`   | Milliseconds since the first frame the callback ran on.     |
| `delta`  | Milliseconds since the previous frame.                      |

Use `delta` for physics that must run at the same speed whatever the frame rate, for example `position += velocity * (delta / 1000)`.

### Batched with Motion

The callback runs in the `update` step of Motion's frame loop, the same frame in which Motion computes its own animations and before it writes styles. Reading layout here can force a synchronous reflow, so if you need to measure, schedule the read with [`frame.read`](/docs/frame) instead.

### Driving motion values

Setting a motion value each frame is often neater than writing styles yourself: Motion batches the write, and the value can be passed through [`useTransform`](/docs/use-transform) or [`useSpring`](/docs/use-spring). For a plain clock, [`useTime`](/docs/use-time) does exactly that.

```js
angle = useMotionValue(0, this);

constructor(owner, args) {
  super(owner, args);
  useAnimationFrame(this, (_time, delta) => {
    this.angle.set(this.angle.get() + delta * 0.1);
  });
}
```

::: warning
Don't set `@tracked` state every frame: that re-renders the template 60 times a second or more. Write to the DOM, or to a motion value.
:::

### Stopping

The callback stops when the owner is destroyed. To stop or pause sooner, guard the callback with a flag, or put it on a smaller owner, like a helper class you destroy with `destroy()` from `@ember/destroyable`.

## Arguments

| Name       | Type                                     | Description                           |
| ---------- | ---------------------------------------- | ------------------------------------- |
| `owner`    | `object`                                 | A destroyable, usually the component. |
| `callback` | `(time: number, delta: number) => void`  | Called once per frame.                |

## Related

- [`useTime`](/docs/use-time)
- [`frame`](/docs/frame)
- [Performance](/docs/performance)

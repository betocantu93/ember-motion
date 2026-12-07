---
title: useSpring
description: A motion value that animates to every new value with a spring, either on its own or following another motion value.
---

# useSpring

`useSpring` creates a motion value that never jumps: whenever its target changes, it springs there. Give it a starting value and `set()` it, or give it another motion value to follow.

```js
import { useSpring } from 'ember-motion';

x = useSpring(0);
// later: this.x.set(100) springs to 100
```

<EmberDemo name="use-spring/follow" title="Following a value with a spring" height="280px">

<<< @/demos/use-spring/follow.gts

</EmberDemo>

## Usage

### With a value

Pass a number, or a string with a unit, to create a spring that starts there:

```js
x = useSpring(0);
width = useSpring('100px', { bounce: 0.3 });
```

`set()` animates to the new value, carrying over any velocity from the animation in progress. `jump()` moves there at once, without a spring.

```js
this.x.set(200); // springs
this.x.jump(0); // snaps
```

### Following another motion value

Pass a motion value and the spring follows it. This is the easiest way to add physical smoothing to something that changes abruptly, like pointer coordinates or scroll progress:

```gjs
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useScroll, useSpring } from 'ember-motion';

export default class SmoothProgress extends Component {
  scroll = useScroll(this);
  scaleX = useSpring(this.scroll.scrollYProgress, {
    stiffness: 100,
    damping: 30,
    restDelta: 0.001,
  });

  <template>
    <motion.div class="progress-bar" @style={{hash scaleX=this.scaleX originX=0}} />
  </template>
}
```

Springs can follow derived values too: `useSpring(useTransform(...))` is a common pattern, as in the [`useVelocity` example](/docs/use-velocity).

### Lifetime

Like [`useTransform`](/docs/use-transform), `useSpring` takes no owner. It stops following when the value it follows is destroyed, so give that value an owner (`useMotionValue(0, this)`). A standalone spring can be stopped with `.destroy()`.

::: info
To follow a value with a tween or inertia instead of a spring, use `followValue(source, transition)` from the [vanilla API](/docs/motion-value-vanilla). It also accepts `skipInitialAnimation: true`, which jumps on the first change instead of animating, handy when a scroll position is restored on page load.
:::

## Options

The second argument accepts the spring options of a [transition](/docs/transitions):

| Name             | Type     | Default | Description                                                                                       |
| ---------------- | -------- | ------- | ------------------------------------------------------------------------------------------------- |
| `stiffness`      | `number` | `100`   | How strongly the spring pulls towards the target. Higher is snappier.                             |
| `damping`        | `number` | `10`    | Opposing force. Lower values oscillate more; `0` never settles.                                   |
| `mass`           | `number` | `1`     | The weight of the moving object. Heavier is slower and more lethargic.                            |
| `visualDuration` | `number` | -       | Seconds until the animation *looks* finished (the rest is bounce). Overrides `stiffness`/`damping`. |
| `bounce`         | `number` | `0.3`   | `0` for no bounce, `1` for a lot. Used with `visualDuration` or `duration`.                       |
| `duration`       | `number` | -       | Total duration in seconds, used with `bounce`.                                                    |
| `velocity`       | `number` | current | Initial velocity.                                                                                 |
| `restSpeed`      | `number` | `2`     | The animation ends when moving slower than this, in units per second (`0.01` for small ranges)... |
| `restDelta`      | `number` | `0.5`   | ...and closer than this to the target (`0.005` for small ranges, like `0` to `1`).               |

## Related

- [Motion values](/docs/motion-value)
- [Transitions](/docs/transitions)
- [`useTransform`](/docs/use-transform)
- [`spring` and easing functions](/docs/easing-functions)

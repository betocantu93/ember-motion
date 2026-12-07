---
title: Transitions
description: Control how ember-motion animates between values. Springs, tweens and inertia, duration, easing, delay, repeat, per-value transitions and defaults with MotionConfig.
---

# Transitions

A transition describes **how** a value animates to its target: with a physical spring, a tween with an easing curve, or inertia that decelerates from a velocity. ember-motion picks good defaults for each value, and `@transition` lets you change them.

<EmberDemo name="transitions/spring" title="Spring with bounce" height="300px">

<<< @/demos/transitions/spring.gts

</EmberDemo>

## Setting a transition

Pass `@transition` to set the default transition for every animation on an element:

```gjs
<motion.div
  @animate={{hash x=100}}
  @transition={{hash ease="easeOut" duration=2}}
/>
```

A `transition` inside a target overrides it for that target only. This is useful for gestures and variants that should feel different:

```gjs
<motion.div
  @animate={{hash scale=1 transition=(hash duration=0.5)}}
  @whileHover={{hash scale=1.2 transition=(hash duration=0.1)}}
/>
```

The transition used is the first one found in this order:

1. The `transition` inside the target being animated (including in a variant).
2. The element's `@transition`.
3. The `@transition` of the nearest [`<MotionConfig>`](/docs/motion-config).
4. Motion's default for the value.

### Default transitions

Without any configuration, transforms animate with a snappy spring: slightly bouncy for `x`, `y` and `rotate`, critically damped for `scale`. Every other value (`opacity`, `color`, `width` …) uses a `0.3` second tween with a gentle ease-out curve. Animations with more than two keyframes default to a `0.8` second tween.

Set a default for a whole subtree with `MotionConfig`:

```gjs
<MotionConfig @transition={{hash type="spring" bounce=0.3}}>
  <motion.div @animate={{hash x=100}} />
</MotionConfig>
```

### Value-specific transitions

Give any value its own transition by naming it inside the transition. The other options act as the default for the remaining values:

<EmberDemo name="transitions/per-value" title="Spring for x, linear opacity" height="260px">

<<< @/demos/transitions/per-value.gts

</EmberDemo>

## Transition types

Set the type with `type`: `"spring"`, `"tween"` or `"inertia"`. A transition you write without a `type` is a tween, so remember `type="spring"` when you set spring options like `bounce` or `stiffness`.

### Tween

A tween animates over a fixed `duration`, following an easing curve.

<EmberDemo name="transitions/easing" title="Easing curves" height="340px">

<<< @/demos/transitions/easing.gts

</EmberDemo>

`ease` accepts:

- A named easing: `"linear"`, `"easeIn"`, `"easeOut"`, `"easeInOut"`, `"circIn"`, `"circOut"`, `"circInOut"`, `"backIn"`, `"backOut"`, `"backInOut"` or `"anticipate"`.
- A cubic bezier, as an array of four numbers: `(array 0.17 0.67 0.83 0.67)`.
- A function that takes and returns a progress value between `0` and `1`, like the ones exported from `ember-motion` (`steps(4)`, `cubicBezier(…)`, `easeOut` …).
- For keyframes, an array of any of the above, one per gap between keyframes.

```gjs
import { steps } from 'ember-motion';

const stepped = steps(5);

<template>
  <motion.div @animate={{hash x=200}} @transition={{hash duration=1 ease=stepped}} />
</template>
```

### Spring

Springs give animations a natural, physical feel, and carry over the velocity of whatever they interrupt. There are two ways to configure one.

**Duration-based.** Set `visualDuration` (or `duration`) and `bounce`. `visualDuration` is the time it takes to visually reach the target; the bounce settles after it. This is the easiest way to make springs that feel consistent alongside tweens:

```gjs
@transition={{hash type="spring" visualDuration=0.4 bounce=0.25}}
```

**Physics-based.** Set `stiffness`, `damping` and `mass`. These springs also take the current velocity into account, so they're the better choice for gesture-driven motion:

```gjs
@transition={{hash type="spring" stiffness=300 damping=20 mass=1}}
```

If both are set, the physics options win.

### Inertia

Inertia decelerates a value based on its starting velocity, like a flicked scroll view. It's what `@drag` uses on release (configured with `@dragTransition`), and with `min`/`max` it bounces into bounds with a spring.

<EmberDemo name="transitions/inertia" title="Fling with inertia" height="260px">

<<< @/demos/transitions/inertia.gts

</EmberDemo>

## Delay

`delay` postpones the animation by a number of seconds. A negative delay starts the animation partway through.

<EmberDemo name="transitions/delay" title="Delay" height="220px">

<<< @/demos/transitions/delay.gts

</EmberDemo>

To delay children relative to each other, use `staggerChildren` or `delayChildren` with [`stagger()`](/docs/stagger) on a parent [variant](/docs/variants#orchestration).

## Repeat

`repeat` runs the animation again a number of times. Use `Infinity` to repeat forever; since `Infinity` isn't available in templates, define a constant in your module. `repeatType` chooses how each repetition plays, and `repeatDelay` waits between them.

<EmberDemo name="transitions/repeat" title="repeatType" height="260px">

<<< @/demos/transitions/repeat.gts

</EmberDemo>

## transitionEnd

`transitionEnd` isn't a transition option but a set of values to apply once an animation completes. It's how you set non-animatable values like `display` at the end of an animation:

```gjs
<motion.div
  @animate={{hash
    opacity=0
    transitionEnd=(hash display="none")
  }}
/>
```

## Options

### Common

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `type` | `"tween" \| "spring" \| "inertia"` | Depends on the value | The kind of animation. |
| `delay` | `number` | `0` | Seconds to wait before starting. Negative values start partway through. |
| `repeat` | `number` | `0` | Number of times to repeat. `Infinity` repeats forever. |
| `repeatType` | `"loop" \| "reverse" \| "mirror"` | `"loop"` | `loop` restarts, `reverse` alternates direction, `mirror` swaps the start and end values each time. |
| `repeatDelay` | `number` | `0` | Seconds to wait between repetitions. |
| `velocity` | `number` | Current velocity | Starting velocity. |

### Tween

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `duration` | `number` | `0.3`, or `0.8` for keyframes | Length of the animation in seconds. |
| `ease` | `string \| number[] \| Function \| Array` | `[0.25, 0.1, 0.35, 1]`, or `"easeInOut"` for keyframes | Easing curve, or one per keyframe gap. |
| `times` | `number[]` | Evenly spaced | Position of each keyframe, from `0` to `1`. |

### Spring

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `visualDuration` | `number` | | Seconds to visually reach the target. Overrides `duration`. |
| `duration` | `number` | `0.8` | Total duration, when `stiffness`/`damping`/`mass` aren't set. |
| `bounce` | `number` | `0.3` | Bounciness from `0` (none) to `1` (very bouncy). Negative values make the spring overdamped. |
| `stiffness` | `number` | `100` | Spring stiffness. Higher values snap more sharply. |
| `damping` | `number` | `10` | Opposing force. `0` oscillates forever. |
| `mass` | `number` | `1` | Mass of the moving object. Higher values feel heavier. |
| `restSpeed` | `number` | `2` | Ends the animation when speed drops below this, in units per second (`0.01` for small values like `scale` and `opacity`). |
| `restDelta` | `number` | `0.5` | Ends the animation when distance to the target drops below this (`0.005` for small values). |

### Inertia

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `power` | `number` | `0.8` | Higher values travel further. |
| `timeConstant` | `number` | `325` | Duration of the deceleration, in milliseconds. |
| `modifyTarget` | `(target: number) => number` | | Adjust the calculated target, e.g. to snap to a grid. |
| `min`, `max` | `number` | | Bounds. Reaching one bounces into it with a spring. |
| `bounceStiffness` | `number` | `500` | Stiffness of the bounce into bounds. |
| `bounceDamping` | `number` | `10` | Damping of the bounce into bounds. |
| `restDelta` | `number` | `0.5` | Ends the animation when distance to the target drops below this. |

### Orchestration

Used in a parent's variant transitions. See [Variants](/docs/variants#orchestration).

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `when` | `false \| "beforeChildren" \| "afterChildren"` | `false` | Run this element's animation before or after its children's. |
| `delayChildren` | `number \| stagger(…)` | `0` | Delay children's animations, or stagger them with `stagger()`. |
| `staggerChildren` | `number` | `0` | Seconds between each child's animation. |
| `staggerDirection` | `1 \| -1` | `1` | Stagger from the first child (`1`) or the last (`-1`). |

## Related

- [Animation](/docs/animation)
- [`spring` & easing functions](/docs/easing-functions)
- [`MotionConfig`](/docs/motion-config)

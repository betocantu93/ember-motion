---
title: animate
description: Motion's imperative animate() function, for animating elements, selectors, motion values, numbers and objects, and building sequences, from Ember actions and modifiers.
---

# animate

`animate()` is Motion's general-purpose animation function. It animates HTML and SVG elements, motion values, single numbers and plain JavaScript objects, and strings several animations together into sequences. ember-motion re-exports it, along with the rest of Motion's vanilla API:

```js
import { animate } from 'ember-motion';

animate('.box', { rotate: 360 }, { duration: 1 });
```

The `motion` components cover most declarative needs. `animate()` is for everything imperative: a response to an event, a custom modifier, an animation on elements you don't render yourself, or a timeline you want to scrub and pause.

<EmberDemo name="animate/modifier" title="animate() in a modifier and an action" height="260px">

<<< @/demos/animate/modifier.gts

</EmberDemo>

## Using it in Ember

### In actions

Call `animate()` from an event handler with an element you have: `event.currentTarget`, a [ref](/docs/create-ref)'s `current`, or a selector:

```js
shake = (event) => {
  animate(event.currentTarget, { x: [0, -8, 8, -4, 4, 0] }, { duration: 0.4 });
};
```

### In modifiers

A modifier is the natural home for animations tied to an element's lifetime. With [ember-modifier](https://github.com/ember-modifier/ember-modifier)'s function-based modifiers, return a function that stops the animation, so it doesn't outlive the element:

```js
import { modifier } from 'ember-modifier';
import { animate } from 'ember-motion';

export const fadeIn = modifier((element, [duration = 0.3]) => {
  const animation = animate(element, { opacity: [0, 1] }, { duration });
  return () => animation.stop();
});
```

```hbs
<p {{fadeIn 0.5}}>Hello</p>
```

### Scoped to a component

[`useAnimate`](/docs/use-animate) gives a component its own `animate()`, whose selectors only match inside the component and whose animations stop when it's destroyed.

## Usage

### Elements and selectors

The first argument can be an element, an array or `NodeList` of elements, or a CSS selector:

```js
animate(element, { opacity: 0 });
animate(this.list.current.children, { y: 0 });
animate('li', { opacity: 1 });
```

A selector is matched against the whole document. In a component, prefer an element, or a selector through [`useAnimate`](/docs/use-animate).

### Values

Keyframes accept any CSS property (in camelCase), CSS variables, SVG attributes and Motion's independent transforms:

```js
animate(element, {
  x: 100, // translateX
  rotate: 45,
  scale: 1.2,
  backgroundColor: '#ff5a1f',
  '--glow': '20px',
});
```

The independent transforms are `x`, `y`, `z`, `rotate`, `rotateX`, `rotateY`, `rotateZ`, `scale`, `scaleX`, `scaleY`, `skew`, `skewX`, `skewY`, `perspective`, plus `originX`, `originY` and `originZ` for `transform-origin`. Each animates on its own, with its own transition if you like.

### Keyframes

An array animates through each value. `null` as the first keyframe means "the current value":

```js
animate(element, { scale: [1, 1.5, 1] });
animate(element, { x: [null, 100, 0] }, { times: [0, 0.3, 1] });
```

### Transitions

The third argument is a [transition](/docs/transitions): `duration`, `delay`, `ease`, `type: "spring"` and the spring options, `repeat`, `repeatType`, `repeatDelay`, and per-value overrides:

```js
animate(
  element,
  { x: 100, opacity: 1 },
  {
    type: 'spring',
    bounce: 0.3,
    opacity: { duration: 0.2, ease: 'linear' },
  },
);
```

Lifecycle callbacks go in the same object: `onUpdate`, `onPlay`, `onComplete`, `onRepeat` and `onStop`.

### Motion values

Pass a [motion value](/docs/motion-value) and a target to animate it. Anything bound to the value, like a `@style`, follows along:

```js
x = useMotionValue(0, this);
reset = () => animate(this.x, 0, { type: 'spring' });
```

### Numbers and strings

Pass a start and end value and read the result in `onUpdate`. Colours and complex strings interpolate too:

```js
animate(0, 100, {
  duration: 2,
  onUpdate: (latest) => (this.counter.current.textContent = Math.round(latest)),
});

animate('#ffb224', '#ff2e63', { onUpdate: (color) => (element.style.color = color) });
```

### Objects

Any object's numeric properties can be animated, which is handy for canvas, WebGL or charting libraries:

```js
const camera = { x: 0, zoom: 1 };

animate(camera, { x: 200, zoom: 2 }, { duration: 1, onUpdate: () => render(camera) });
```

## Sequences

Pass an array of segments instead, and `animate()` plays them one after another on a single timeline. Each segment is `[target, keyframes, options]`:

```js
animate([
  ['.card', { opacity: 1, y: 0 }],
  ['.card h2', { opacity: 1 }, { at: '-0.1' }],
  ['.card li', { opacity: 1, x: 0 }, { delay: stagger(0.05) }],
]);
```

The `at` option places a segment on the timeline:

| `at`        | Starts                                                         |
| ----------- | -------------------------------------------------------------- |
| `1`         | At 1 second.                                                   |
| `"+0.5"`    | 0.5 seconds after the previous segment ends.                   |
| `"-0.5"`    | 0.5 seconds before the previous segment ends.                  |
| `"<"`       | With the previous segment.                                     |
| `"label"`   | At a label. Add one with a string segment: `'label'`, or `{ name: 'label', at: 1 }`. |

Segments can also animate motion values, numbers and objects, and a function segment, `[(progress) => {}, { duration: 1 }]`, calls back on every frame.

The second argument configures the whole sequence:

| Option              | Description                                                     |
| ------------------- | --------------------------------------------------------------- |
| `duration`          | Scale the sequence to last exactly this many seconds.           |
| `delay`             | Wait before starting.                                           |
| `defaultTransition` | A transition for every segment that doesn't specify one.        |
| `repeat`, `repeatType`, `repeatDelay` | Repeat the whole sequence.                    |
| `onComplete`        | Called when the sequence finishes.                              |

## Playback controls

`animate()` returns controls for the animation (or the whole sequence). They're also a promise, so you can `await` an animation:

<EmberDemo name="animate/controls" title="Controlling a sequence" height="280px">

<<< @/demos/animate/controls.gts

</EmberDemo>

| Member         | Description                                                                         |
| -------------- | ----------------------------------------------------------------------------------- |
| `time`         | The current time, in seconds. Set it to seek.                                       |
| `speed`        | Playback rate. `2` is double speed, `-1` plays backwards, `0` pauses.               |
| `duration`     | The total duration, in seconds.                                                     |
| `state`        | `"idle"`, `"running"`, `"paused"` or `"finished"`.                                  |
| `play()`       | Play, or resume after `pause()`.                                                    |
| `pause()`      | Pause at the current time.                                                          |
| `complete()`   | Jump to the end and finish.                                                         |
| `stop()`       | Stop where it is. A stopped animation can't be resumed.                             |
| `cancel()`     | Stop and return the elements to their state before the animation.                   |
| `then()`, `finished` | Resolve when the animation finishes.                                          |

```js
const animation = animate(element, { x: 100 });
animation.pause();
animation.time = 0.5;
await animation;
```

::: info
In ember-motion, `animate()` returns Motion's `Timeline`, which adds more control over sequences: `seek(timeOrLabel)`, `playTo(timeOrLabel)`, `reverse()` and a settable `progress` from `0` to `1`.
:::

## Performance

Motion runs `opacity`, `transform`, `filter` and `clip-path` animations with the browser's Web Animations API where possible, so they can stay smooth on the compositor even while the main thread is busy. Other values are animated on Motion's frame loop, batched with everything else that frame. See the [performance guide](/docs/performance).

## Related

- [`useAnimate`](/docs/use-animate)
- [`stagger()`](/docs/stagger)
- [Transitions](/docs/transitions)
- [Easing functions](/docs/easing-functions)
- [`scroll()`](/docs/scroll)

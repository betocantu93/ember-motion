---
title: useAnimate
description: A scoped animate() function for imperative animations in a component, with selectors limited to the component's DOM and every animation stopped when it's destroyed.
---

# useAnimate

`useAnimate` gives a component its own copy of [`animate()`](/docs/animate). Its selectors only match elements inside the component, and every animation it starts is stopped when the component is destroyed.

Use it when an animation is easier to describe as a sequence of steps than as state: onboarding flourishes, success feedback, a multi-step reveal, or coordinating elements that aren't motion components.

```js
import { useAnimate } from 'ember-motion';

animation = useAnimate(this);
scope = this.animation[0];
animate = this.animation[1];
```

<EmberDemo name="use-animate/sequence" title="A scoped sequence" height="320px">

<<< @/demos/use-animate/sequence.gts

</EmberDemo>

## Usage

`useAnimate(owner)` returns a pair: a **scope** ref and an **animate** function. Attach the scope to the component's root element as a modifier:

```gjs
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { useAnimate } from 'ember-motion';

export default class Celebrate extends Component {
  animation = useAnimate(this);
  scope = this.animation[0];
  animate = this.animation[1];

  celebrate = () => {
    this.animate('.star', { rotate: 360, scale: [1, 1.4, 1] }, { duration: 0.6 });
  };

  <template>
    <div {{this.scope}}>
      <span class="star">★</span>
      <button type="button" {{on "click" this.celebrate}}>Celebrate</button>
    </div>
  </template>
}
```

::: tip
JavaScript doesn't allow destructuring in class fields, so `[scope, animate] = useAnimate(this)` isn't valid. Store the pair, then pick it apart in the next fields as above. Fields run in order, so this works.
:::

### Scoped selectors

A selector passed to the scoped `animate` is resolved with `scope.current.querySelectorAll()`, so `"li"` only matches list items inside this component, even when the same component is rendered several times on the page.

You can also animate the scope element itself, or any element you hold:

```js
this.animate(this.scope.current, { opacity: 1 });
this.animate(event.currentTarget, { scale: 0.9 });
```

### Everything `animate()` can do

The scoped function accepts every form of the vanilla [`animate()`](/docs/animate): elements and selectors, motion values, plain numbers and objects, and sequences. It returns the same playback controls, which can be awaited:

```js
async success() {
  await this.animate('.check', { pathLength: 1 }, { duration: 0.4 });
  await this.animate('.label', { opacity: 1, y: 0 });
}
```

### Sequences

Pass an array of segments to animate several elements as one timeline. Each segment is `[target, keyframes, options]`, and `at` places it relative to the others:

```js
this.animate([
  ['.card', { opacity: [0, 1], y: [20, 0] }],
  ['.title', { opacity: 1 }, { at: '-0.1' }], // 0.1s before the previous segment ends
  ['li', { x: [-20, 0], opacity: 1 }, { delay: stagger(0.05), at: '<' }], // with the previous segment
  'icons', // a label
  ['.icon', { scale: [0, 1] }, { at: 'icons' }],
]);
```

| `at`            | Starts                                                       |
| --------------- | ------------------------------------------------------------ |
| `0.5`           | At an absolute time, in seconds.                             |
| `"+0.5"`        | 0.5s after the end of the previous segment.                  |
| `"-0.2"`        | 0.2s before the end of the previous segment.                 |
| `"<"`           | At the same time as the previous segment.                    |
| `"label"`       | At a label added earlier in the sequence.                    |

See [animate: sequences](/docs/animate#sequences) for the options a sequence accepts, like `repeat` and `defaultTransition`.

### Stopping on destroy

When the owner is destroyed, every animation started by the scoped `animate` is stopped. A component that's removed in the middle of a long sequence doesn't leave animations running against detached elements.

To stop sooner, keep the controls it returns:

```js
spin = () => {
  this.spinning = this.animate('.loader', { rotate: 360 }, { repeat: Infinity, ease: 'linear', duration: 1 });
};
stopSpin = () => this.spinning?.stop();
```

### Exit-like flows

A component can play an animation before it's removed by awaiting the animation, then changing the state that removes it:

```js
close = async () => {
  await this.animate(this.scope.current, { opacity: 0, scale: 0.9 }, { duration: 0.2 });
  this.args.onClose();
};
```

For exit animations that run when the parent removes the element, without the element having to ask, use [`<AnimatePresence>`](/docs/animate-presence) with `@exit`, or [`usePresence`](/docs/use-presence).

### Reduced motion

If the device is set to reduce motion when the component is created, the scoped `animate` skips transform and layout animations, jumping straight to their end, while opacity and colour still animate.

::: warning Not yet supported
In Motion for React, `useAnimate` also follows the `reducedMotion` and `skipAnimations` settings of the nearest `MotionConfig`. In ember-motion it only reads the device setting; `<MotionConfig>` doesn't affect it yet.
:::

## Arguments

| Name    | Type     | Description                           |
| ------- | -------- | ------------------------------------- |
| `owner` | `object` | A destroyable, usually the component. |

**Returns** `[scope, animate]`: an [`ElementRef`](/docs/create-ref) to attach to the root element, and a scoped [`animate`](/docs/animate) function.

## Related

- [`animate()`](/docs/animate)
- [`stagger()`](/docs/stagger)
- [`useAnimationControls`](/docs/use-animation-controls)
- [`createRef`](/docs/create-ref)

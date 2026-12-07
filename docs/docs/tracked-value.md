---
title: trackedValue
description: Bridge a motion value into Glimmer's tracked state, so templates, getters and conditionals can depend on it. Ember only.
---

# trackedValue

`trackedValue` copies a [motion value](/docs/motion-value) into tracked state. Templates and getters that read it re-render when the value changes, like any `@tracked` property.

```js
import { trackedValue } from 'ember-motion';

progress = trackedValue(this, this.scroll.scrollYProgress);
// this.progress.current
```

::: info Ember only
Motion for React has no equivalent: a React component can read a motion value during render and subscribe with `useMotionValueEvent`. In Ember, autotracking needs tracked state, which is what `trackedValue` provides.
:::

<EmberDemo name="tracked-value/percent" title="Scroll progress in the template" height="300px">

<<< @/demos/tracked-value/percent.gts

</EmberDemo>

## Usage

Pass the owner (usually the component) and the motion value. The returned object has one tracked property, `current`, which holds the value's latest state:

```gjs
import Component from '@glimmer/component';
import { useScroll, trackedValue } from 'ember-motion';

export default class Chapter extends Component {
  scroll = useScroll(this);
  progress = trackedValue(this, this.scroll.scrollYProgress);

  get isFinished() {
    return this.progress.current > 0.95;
  }

  <template>
    {{#if this.isFinished}}
      <button type="button">Next chapter</button>
    {{/if}}
  </template>
}
```

It's subscribed to the value's `"change"` event until the owner is destroyed.

### When to use it

Use `trackedValue` when a motion value needs to influence **what** is rendered:

- Conditionals: show a "back to top" button after the reader scrolls past the fold.
- Classes and attributes: toggle `aria-hidden` or an `is-active` class.
- Getters combining a motion value with other tracked state.
- Passing the value to a component that expects plain data.

### When not to use it

Every change to `current` re-renders whatever reads it, which is the cost motion values exist to avoid. Skip `trackedValue` when you only need to:

- **Style an element.** Pass the motion value to `@style` directly; Motion writes it without a render.
- **Show it as text.** Use [`<MotionText>`](/docs/motion-text), which updates its text node directly.
- **Derive another animated value.** Use [`useTransform`](/docs/use-transform).
- **Run a side effect.** Use [`useMotionValueEvent`](/docs/use-motion-value-event).

If the template only cares about a threshold ("is it past 95%?"), the cheapest option is a `"change"` listener that sets a `@tracked` boolean only when the answer flips, so the template re-renders twice rather than every frame:

```js
@tracked isFinished = false;

constructor(owner, args) {
  super(owner, args);
  useMotionValueEvent(this, this.scroll.scrollYProgress, 'change', (latest) => {
    const isFinished = latest > 0.95;
    if (isFinished !== this.isFinished) this.isFinished = isFinished;
  });
}
```

## Arguments

| Name    | Type          | Description                           |
| ------- | ------------- | ------------------------------------- |
| `owner` | `object`      | A destroyable, usually the component. |
| `value` | `MotionValue` | The motion value to mirror.           |

**Returns** an object whose tracked `current` property holds the latest value.

## Related

- [Motion values](/docs/motion-value)
- [`useMotionValueEvent`](/docs/use-motion-value-event)
- [`<MotionText>`](/docs/motion-text)

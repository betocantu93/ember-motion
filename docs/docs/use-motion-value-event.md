---
title: useMotionValueEvent
description: Subscribe to a motion value's change and animation events from a component, with the listener removed automatically when the component is destroyed.
---

# useMotionValueEvent

`useMotionValueEvent` listens to an event on a [motion value](/docs/motion-value) for as long as its owner lives. It's `value.on(event, callback)` with the clean-up handled for you.

```js
import { useMotionValueEvent } from 'ember-motion';

useMotionValueEvent(this, this.x, 'change', (latest) => {
  console.log('x is now', latest);
});
```

<EmberDemo name="use-motion-value-event/log" title="Listening to events" height="300px">

<<< @/demos/use-motion-value-event/log.gts

</EmberDemo>

## Usage

Pass the owner first (usually the component, `this`), then the motion value, the event name and a callback. Call it from the constructor, once the motion value exists:

```gjs
import Component from '@glimmer/component';
import { useScroll, useMotionValueEvent } from 'ember-motion';

export default class Header extends Component {
  scroll = useScroll(this);

  constructor(owner, args) {
    super(owner, args);
    useMotionValueEvent(this, this.scroll.scrollY, 'change', (latest) => {
      this.args.onScroll?.(latest);
    });
  }
}
```

When the owner is destroyed the listener is removed. It also returns the unsubscribe function, in case you want to stop listening earlier.

### Events

| Event                 | Callback               | Fires when                                         |
| --------------------- | ---------------------- | -------------------------------------------------- |
| `"change"`            | `(latest) => void`     | The value changes, at most once per frame.         |
| `"animationStart"`    | `() => void`           | An animation starts on the value.                  |
| `"animationComplete"` | `() => void`           | An animation finishes.                             |
| `"animationCancel"`   | `() => void`           | An animation is stopped before it finishes.        |
| `"destroy"`           | `() => void`           | The value is destroyed.                            |

### Updating tracked state

A `"change"` callback can set `@tracked` properties, which is the right thing for state that changes now and then, like "the header is hidden" or "the user scrolled past the hero". Avoid copying every change into tracked state just to display it: that brings back a re-render per frame. To show a motion value, use [`<MotionText>`](/docs/motion-text); to read it from a getter, [`trackedValue`](/docs/tracked-value) does the subscription for you.

```js
@tracked isHidden = false;

constructor(owner, args) {
  super(owner, args);
  useMotionValueEvent(this, this.scroll.scrollY, 'change', (latest) => {
    const previous = this.scroll.scrollY.getPrevious() ?? 0;
    const isHidden = latest > previous && latest > 150;
    // Only touches tracked state when the answer changes.
    if (isHidden !== this.isHidden) this.isHidden = isHidden;
  });
}
```

## Arguments

| Name       | Type                         | Description                                       |
| ---------- | ---------------------------- | ------------------------------------------------- |
| `owner`    | `object`                     | A destroyable, usually the component.             |
| `value`    | `MotionValue`                | The value to listen to.                           |
| `event`    | `string`                     | One of the events above.                          |
| `callback` | `function`                   | Called with the event's arguments.                |

**Returns** a function that removes the listener.

## Related

- [Motion values](/docs/motion-value)
- [`trackedValue`](/docs/tracked-value)
- [`useScroll`](/docs/use-scroll)

---
title: usePresence
description: Let any element inside AnimatePresence run its own exit, whether with animate(), CSS or anything else, and remove it only when it's ready. Includes useIsPresent and usePresenceData.
---

# usePresence

`<AnimatePresence>` holds removed motion elements on screen while their `@exit` animations play. `usePresence` extends the same courtesy to anything else: a plain element animated with [`animate()`](/docs/animate), a CSS transition, a canvas, a third-party widget. It tells you when the element starts to exit, and waits until you say it's safe to remove.

```js
import { usePresence, animate } from 'ember-motion';

presence = usePresence({
  onExit: (element) => animate(element, { opacity: 0 }),
});
```

```hbs
<div {{this.presence}}>...</div>
```

<EmberDemo name="use-presence/exit" title="A custom exit" height="300px">

<<< @/demos/use-presence/exit.gts

</EmberDemo>

## Usage

### A handle that is also a modifier

React's `usePresence` reads the presence context of the component that calls it. Glimmer has no context, so in ember-motion `usePresence()` returns a **presence handle** that is also a modifier. Apply it to an element inside `<AnimatePresence>`, and the handle finds the presence child that element belongs to:

```gjs
import Component from '@glimmer/component';
import { usePresence, animate } from 'ember-motion';

export default class Toast extends Component {
  presence = usePresence({
    onExit: (element) => animate(element, { x: 300, opacity: 0 }, { duration: 0.3 }),
  });

  <template>
    <div class="toast" {{this.presence}}>{{@message}}</div>
  </template>
}
```

```gjs
<template>
  <AnimatePresence>
    {{#each this.toasts key="id" as |toast|}}
      <Toast @message={{toast.message}} />
    {{/each}}
  </AnimatePresence>
</template>
```

The element with the modifier can be anywhere inside the removed block, not only at its top level.

### `onExit`

`onExit(element, safeToRemove)` is called when the element starts to exit. Either return a promise, and the element is removed once it settles (whether it resolves or rejects), or call `safeToRemove()` yourself when you're done:

```js
// A promise: animate() controls are awaitable.
presence = usePresence({
  onExit: (element) => animate(element, { height: 0, opacity: 0 }),
});

// A callback, e.g. for a CSS transition.
presence = usePresence({
  onExit: (element, safeToRemove) => {
    element.addEventListener('transitionend', safeToRemove, { once: true });
    element.classList.add('is-leaving');
  },
});
```

Exits run alongside any `@exit` animations of motion elements in the same block. The block is removed when all of them have finished.

::: warning
If you neither return a promise nor call `safeToRemove`, the element stays on screen forever.
:::

### `isPresent` and `safeToRemove`

The handle has tracked properties you can read from JavaScript:

| Property       | Type                   | Description                                                                 |
| -------------- | ---------------------- | --------------------------------------------------------------------------- |
| `isPresent`    | `boolean`              | `true` until the element starts to exit, then `false`.                      |
| `safeToRemove` | `(() => void) \| null` | While exiting, call to let the element be removed. `null` while present.    |
| `custom`       | `unknown`              | The `@custom` value of the enclosing `<AnimatePresence>`.                   |

::: info Ember difference
Glimmer stops rendering removed content, even while `<AnimatePresence>` keeps it on screen. So templates inside the exiting element **don't** update when `isPresent` turns `false`. Use these properties from JavaScript: in `onExit`, or in code that holds on to the handle, rather than writing `{{#if this.presence.isPresent}}`.
:::

### `useIsPresent`

`useIsPresent()` returns a handle that tracks `isPresent` without holding up removal. Use it to react to an exit starting (pausing a video, cancelling a request, logging) when the element itself needs no exit of its own.

```js
presence = useIsPresent();
```

### `usePresenceData`

`usePresenceData()` returns a non-blocking handle like `useIsPresent`, for reading `custom`: the data passed to `<AnimatePresence @custom>`. It's the way a component learns, for example, which direction a slideshow is moving as its slide exits:

```js
presence = usePresenceData();

onExit = () => {
  const direction = this.presence.custom; // e.g. 1 or -1
};
```

### Propagating exits

By default, a nested `<AnimatePresence>` only animates its own children as they're removed. If its whole parent block is removed, nested exits are skipped. Set `@propagate={{true}}` and, when an ancestor presence child exits, the nested children run their exits too, and the ancestor waits for them:

```hbs
<AnimatePresence>
  {{#if this.isPanelOpen}}
    <motion.div @exit={{hash opacity=0}}>
      <AnimatePresence @propagate={{true}}>
        {{#each this.items as |item|}}
          <motion.li @exit={{hash x=-40}}>{{item}}</motion.li>
        {{/each}}
      </AnimatePresence>
    </motion.div>
  {{/if}}
</AnimatePresence>
```

## API

### `usePresence(options?)`

| Option      | Type                                               | Default | Description                                                         |
| ----------- | -------------------------------------------------- | ------- | ------------------------------------------------------------------- |
| `onExit`    | `(element, safeToRemove) => void \| Promise`       | -       | Called when the element starts to exit.                             |
| `subscribe` | `boolean`                                          | `true`  | Hold the element on screen until `safeToRemove`. `false` is `useIsPresent`. |

**Returns** a `PresenceHandle`, typed as `PresenceModifier` so Glint accepts it in modifier position.

### `useIsPresent()` and `usePresenceData()`

Return a `PresenceHandle` with `subscribe: false`.

Outside `<AnimatePresence>`, a handle does nothing: `isPresent` stays `true` and `custom` is `undefined`.

## Related

- [AnimatePresence](/docs/animate-presence)
- [Exit animations](/docs/exit-animations)
- [`useAnimate`](/docs/use-animate)
- [`animate()`](/docs/animate)

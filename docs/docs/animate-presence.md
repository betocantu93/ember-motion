# AnimatePresence

When Glimmer removes an element, it is gone at once. `<AnimatePresence>` delays that removal: any motion element inside it that has an `@exit` animation plays it first, and the element leaves the DOM once that animation has finished.

```gjs
import { motion, AnimatePresence } from 'ember-motion';

<template>
  <AnimatePresence>
    {{#if @isOpen}}
      <motion.div @exit={{hash opacity=0}} />
    {{/if}}
  </AnimatePresence>
</template>
```

## Usage

Wrap the conditional, not the element. `<AnimatePresence>` has to stay rendered while its children come and go, so it should sit outside the `{{#if}}` or `{{#each}}` whose blocks are added and removed.

<EmberDemo name="animate-presence/toggle" title="Enter and exit">

<<< @/demos/animate-presence/toggle.gts

</EmberDemo>

`@exit` accepts the same values as `@animate`: a target object, a variant name, or a list of variant names. A `transition` inside the exit target overrides the element's own `@transition` for the exit only.

```hbs
<motion.div
  @animate={{hash opacity=1}}
  @exit={{hash opacity=0 transition=(hash duration=0.2)}}
/>
```

### Which elements exit

A "presence child" is each top-level block that disappears: the body of an `{{#if}}`, or one iteration of an `{{#each}}`. Every motion element in that block plays its exit animation together, including nested ones, and the block is removed once all of them have finished.

Elements without an `@exit` don't hold the block back. If nothing in the block has an exit animation, it is removed immediately, as it would be without `<AnimatePresence>`.

### Keys

React swaps an element by changing its `key`. In Ember, use `{{#each}}` with `key`. Because a one-item list keyed by a value is replaced whenever that value changes, it is a handy way to animate one element out while its successor animates in:

```hbs
<AnimatePresence>
  {{#each (array this.slide) key="@identity" as |slide|}}
    <motion.img src={{slide.src}} @initial={{hash x=300}} @animate={{hash x=0}} @exit={{hash x=-300}} />
  {{/each}}
</AnimatePresence>
```

`array` is a template keyword in Ember 7.1 and newer, so it needs no import (see [Installation](./installation#template-keywords-on-ember-before-7-1) for older versions).

## Modes

`@mode` decides how entering and exiting children share the stage.

### `sync`

The default. New children enter as soon as they are rendered, while old ones are still exiting. Both are in the layout at the same time, so you'll usually position one of them absolutely.

### `wait`

Entering children stay hidden until every exiting child has gone. Only one child is visible at a time, which suits slideshows and step-by-step flows.

<EmberDemo name="animate-presence/slideshow" title="Slideshow (mode=&quot;wait&quot;)">

<<< @/demos/animate-presence/slideshow.gts

</EmberDemo>

### `popLayout`

The exiting element is "popped" out of the layout: it is absolutely positioned at the place and size it had, so the siblings around it reflow immediately. Pair it with `@layout` on the siblings and they animate into the gap.

<EmberDemo name="animate-presence/list" title="List (mode=&quot;popLayout&quot;)">

<<< @/demos/animate-presence/list.gts

</EmberDemo>

::: tip
The popped element is positioned relative to its nearest positioned ancestor. Give the container `position: relative` (or any other non-static position), as in the `<ul>` above.
:::

## Dynamic exits with `@custom`

An exit is decided when the element is removed, but by then the element's own args no longer update: its block is gone from the template. To change how something leaves at the last moment, pass the data to `<AnimatePresence @custom>` and use variants written as functions. Exiting children receive the presence's `custom` value instead of their own.

```gjs
const variants = {
  enter: (direction) => ({ x: direction > 0 ? 300 : -300, opacity: 0 }),
  center: { x: 0, opacity: 1 },
  exit: (direction) => ({ x: direction < 0 ? 300 : -300, opacity: 0 }),
};

<template>
  <AnimatePresence @custom={{this.direction}} @mode="wait">
    {{#each (array this.page) key="@identity" as |page|}}
      <motion.div
        @custom={{this.direction}}
        @variants={{variants}}
        @initial="enter"
        @animate="center"
        @exit="exit"
      >{{page}}</motion.div>
    {{/each}}
  </AnimatePresence>
</template>
```

The slideshow demo above uses this pattern to slide in the direction you navigate.

## Skipping the first animation

By default, children that are present when `<AnimatePresence>` first renders play their `@initial` → `@animate` animation. Set `@initial={{false}}` to start them at their `@animate` values instead. Children added later still animate in.

```hbs
<AnimatePresence @initial={{false}}>
  {{#if this.isVisible}}
    <motion.div @initial={{hash opacity=0}} @animate={{hash opacity=1}} @exit={{hash opacity=0}} />
  {{/if}}
</AnimatePresence>
```

## Knowing when everything has left

`@onExitComplete` is called once all exiting children have been removed. Use it to clean up, or to chain the next step of a sequence.

```hbs
<AnimatePresence @onExitComplete={{this.reset}}>
```

## Shared layout

A child with `@layoutId` hands its position over to the next element that mounts with the same `@layoutId`. If the old element is exiting inside `<AnimatePresence>`, it stays in the DOM until the new one has finished animating from it. See [Layout animations](./layout-animations.md#shared-layout-animations).

## Custom exits in JavaScript

To run an exit that isn't a motion element's `@exit` (a `useAnimate` sequence, a canvas effect, a fetch), use [`usePresence`](/docs/use-presence). It returns a handle you put on an element as a modifier; its `onExit` callback runs when that element's block is removed, and the block stays until the callback's promise settles.

```gjs
import Component from '@glimmer/component';
import { animate, usePresence } from 'ember-motion';

export default class Note extends Component {
  presence = usePresence({
    onExit: (element) => animate(element, { opacity: 0, filter: 'blur(8px)' }).finished,
  });

  <template><p {{this.presence}}>{{yield}}</p></template>
}
```

## Nested presences

By default, a nested `<AnimatePresence>` that is removed along with its parent's child doesn't animate its own children out: only the outer exit plays. Set `@propagate={{true}}` on the inner one and its children's exits run as well.

## Differences from React

- There is no `key` prop. Presence children are the blocks of `{{#if}}` and `{{#each}}` (see [Keys](#keys)).
- Several children can share a single `<AnimatePresence>`, just as in React: each block exits on its own.
- Exiting elements get the `data-motion-exiting` and `inert` attributes, so they can't be clicked or focused while they leave. In `wait` mode, children waiting to enter get `data-motion-waiting`.

## Props

| Arg               | Type                              | Default  | Description                                                                            |
| ----------------- | --------------------------------- | -------- | -------------------------------------------------------------------------------------- |
| `@initial`        | `boolean`                         | `true`   | `false` skips the enter animation of children present on first render.                |
| `@mode`           | `"sync" \| "wait" \| "popLayout"` | `"sync"` | How entering and exiting children are sequenced.                                       |
| `@custom`         | `any`                             |          | Passed to the variant functions of exiting children instead of their own `@custom`.    |
| `@onExitComplete` | `() => void`                      |          | Called when every exiting child has been removed.                                      |
| `@anchorX`        | `"left" \| "right"`               | `"left"` | `popLayout` only: the side a popped element is pinned to horizontally.                 |
| `@anchorY`        | `"top" \| "bottom"`               | `"top"`  | `popLayout` only: the side a popped element is pinned to vertically.                   |
| `@propagate`      | `boolean`                         | `false`  | When an ancestor `<AnimatePresence>` removes this one, play this one's exits too.      |

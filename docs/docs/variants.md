---
title: Variants
description: Name animation targets with variants, propagate them through a tree of motion elements, and orchestrate children with staggerChildren, delayChildren, stagger() and when.
---

# Variants

Variants are named targets. Instead of writing a target inline, you define a set of them and animate between them by label:

```gjs
const variants = {
  visible: { opacity: 1 },
  hidden: { opacity: 0 },
};

<template>
  <motion.div @variants={{variants}} @initial="hidden" @animate="visible" />
</template>
```

That alone tidies up templates, but variants really shine in trees: a label set on a parent flows down to every motion child, so one tracked property can orchestrate a whole component, with staggered, sequenced animations.

<EmberDemo name="variants/stagger" title="Variants propagating to children" height="380px">

<<< @/demos/variants/stagger.gts

</EmberDemo>

## Defining variants

Pass an object of targets to `@variants`. Each target is anything you could pass to `@animate`, including a `transition` and `transitionEnd`:

```js
const box = {
  resting: { scale: 1, rotate: 0 },
  excited: {
    scale: 1.2,
    rotate: 90,
    transition: { type: 'spring', bounce: 0.5 },
  },
};
```

Then refer to them by label anywhere a target is accepted: `@initial`, `@animate`, `@exit` and the gesture args (`@whileHover`, `@whileTap`, `@whileFocus`, `@whileDrag`, `@whileInView`).

<EmberDemo name="variants/labels" title="Animating between labels" height="280px">

<<< @/demos/variants/labels.gts

</EmberDemo>

Defining variants at module scope, as in these examples, keeps the same object across renders. Defining them in a class field works just as well.

### Multiple labels

Pass an array of labels to apply several variants at once. Later labels win where they set the same value:

```gjs
<motion.div @variants={{variants}} @animate={{array "visible" "danger"}} />
```

## Propagation

When a motion element has a variant label in `@initial` or `@animate`, its motion children with `@variants` inherit that label. They don't need their own `@initial` or `@animate`; changing the parent's label animates every child whose `@variants` defines it.

```gjs
<motion.ul @variants={{list}} @initial="hidden" @animate={{this.state}}>
  <motion.li @variants={{item}} />
  <motion.li @variants={{item}} />
</motion.ul>
```

Labels flow through any number of motion elements, including ones in between that don't use variants at all. A child stops inheriting when it sets its own labels in `@initial` or `@animate`, or when `@inherit={{false}}` is set.

::: warning
An element with `@variants` that inherits labels and also has an object `@animate` mixes both: it takes the inherited `@initial` label but never the inherited `@animate` one. Put the object animation on a wrapping or inner element instead.
:::

The same applies to gestures: a parent's `@whileHover="hover"` animates every descendant whose variants define `hover`.

<EmberDemo name="variants/inherit" title="Gesture labels and @inherit" height="240px">

<<< @/demos/variants/inherit.gts

</EmberDemo>

## Orchestration

By default children animate at the same time as their parent. A parent's variant transition can schedule them instead.

### staggerChildren and delayChildren

`delayChildren` delays all children by a number of seconds. `staggerChildren` adds a delay between each child, in the order they appear; set `staggerDirection` to `-1` to start from the last.

```js
const list = {
  open: { transition: { delayChildren: 0.1, staggerChildren: 0.07 } },
  closed: { transition: { staggerChildren: 0.05, staggerDirection: -1 } },
};
```

### stagger()

For more control, pass `delayChildren` the [`stagger()`](/docs/stagger) function. It can start from the first, last or centre child, or from any index, and ease the delays:

<EmberDemo name="variants/stagger-from" title="stagger() from the centre" height="340px">

<<< @/demos/variants/stagger-from.gts

</EmberDemo>

```js
import { stagger } from 'ember-motion';

const grid = {
  visible: {
    transition: { delayChildren: stagger(0.05, { from: 'center', ease: 'easeOut' }) },
  },
};
```

### when

`when` sequences a parent's own animation relative to its children: `"beforeChildren"` finishes the parent's animation first, `"afterChildren"` waits for the children.

<EmberDemo name="variants/when" title="beforeChildren / afterChildren" height="260px">

<<< @/demos/variants/when.gts

</EmberDemo>

## Dynamic variants

A variant can be a function. It's called with the element's `@custom` value when it's resolved, so each element can animate differently from the same definition:

<EmberDemo name="variants/dynamic" title="Variants with @custom" height="260px">

<<< @/demos/variants/dynamic.gts

</EmberDemo>

The function also receives the element's current values and velocity as second and third arguments.

`@custom` is also how exit animations get fresh data: an element that's already been removed can't receive new args, so `<AnimatePresence @custom>` passes a value to the exit variants of the children leaving it. See [AnimatePresence](/docs/animate-presence).

## Variants and the modifier

The [`{{motion}}` modifier](/docs/motion-modifier) takes the same options, so variants propagate between modifier-animated elements and components alike:

```gjs
<ul {{motion variants=list initial="hidden" animate="visible"}}>
  <li {{motion variants=item}}>Tomato</li>
  <motion.li @variants={{item}}>Cucumber</motion.li>
</ul>
```

## Options

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@variants` | `{ [label]: Target \| (custom, current, velocity) => Target }` | | Named targets for this element. |
| `@initial`, `@animate`, `@exit`, `@while*` | `string \| string[]` | | Variant labels to apply. |
| `@custom` | `unknown` | | Passed to dynamic variants. |
| `@inherit` | `boolean` | `true` | Set to `false` to stop inheriting labels from the parent. |

Orchestration options (`when`, `delayChildren`, `staggerChildren`, `staggerDirection`) are listed in [Transitions](/docs/transitions#orchestration).

## Related

- [Animation](/docs/animation)
- [Gestures](/docs/gestures)
- [`useAnimationControls`](/docs/use-animation-controls) for starting variants imperatively.

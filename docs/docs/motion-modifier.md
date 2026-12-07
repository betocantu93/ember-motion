---
title: "{{motion}} modifier"
description: Animate any element, or any component that spreads ...attributes, with the {{motion}} modifier. It takes the same options as the motion component's args.
---

# `{{motion}}` modifier

`motion` is also a modifier. Apply it to any element to give that element everything a [motion component](/docs/motion-component) has: animations, gestures, exit and layout animations, all from named arguments.

<EmberDemo name="motion-modifier/basic" title="{{motion}} on a div" height="240px">

<<< @/demos/motion-modifier/basic.gts

</EmberDemo>

## Usage

Import `motion` (the same import as the components) and use it in modifier position. Its named arguments are the motion component's args without the `@`:

```gjs
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div
    class="box"
    {{motion
      initial=(hash opacity=0)
      animate=(hash opacity=1)
      whileHover=(hash scale=1.1)
      transition=(hash duration=0.4)
    }}
  ></div>
</template>
```

Every option on the [motion component reference](/docs/motion-component#args) is supported: `initial`, `animate`, `exit`, `transition`, `variants`, `style`, the gesture options and callbacks, `drag*`, `layout*`, `custom`, `inherit` and `transformTemplate`. Arguments are autotracked, so a tracked value read in one animates the element when it changes.

## When to use the modifier

The modifier and the components share one implementation, so pick whichever reads better:

- **Existing markup.** Add animation to templates without changing their elements, wrappers or CSS selectors.
- **Components you don't own.** Animate a component from an addon or your design system, as long as it spreads `...attributes` (see below).
- **Elements with many attributes**, where splitting HTML attributes from `@args` keeps the template readable. Or the opposite: some find `@args` on a component clearer. It's a matter of taste.

Use `<motion.*>` components when you want the element itself to be obviously animated, or need a dynamic tag (`<Motion @tag>`).

## Variants and trees

Modifier-animated elements take part in variant propagation, `<AnimatePresence>`, `<MotionConfig>` and `<LayoutGroup>` exactly like motion components, and mix freely with them:

<EmberDemo name="motion-modifier/list" title="Variants with the modifier" height="280px">

<<< @/demos/motion-modifier/list.gts

</EmberDemo>

## On components

Modifiers applied to a component invocation are forwarded to the element where the component spreads `...attributes`. So any component that spreads `...attributes` can be animated from outside:

```gjs
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';
import Card from './card';

<template>
  <Card
    @title="Hello"
    {{motion initial=(hash opacity=0 y=20) animate=(hash opacity=1 y=0)}}
  />
</template>
```

This is ember-motion's equivalent of Motion for React's `motion.create(Component)`. There's a [live example](/docs/motion-component#animating-your-own-components) on the motion component page.

::: tip
If a component spreads `...attributes` on more than one element, the modifier is applied to each of them, and each animates independently.
:::

## Exit animations

Elements with the modifier animate out inside `<AnimatePresence>` like any motion element:

```gjs
<AnimatePresence>
  {{#if this.isOpen}}
    <div class="toast" {{motion animate=(hash y=0) exit=(hash y=50 opacity=0)}}></div>
  {{/if}}
</AnimatePresence>
```

## Combining with other modifiers

`{{motion}}` composes with other modifiers on the same element, including `{{on}}` and refs from [`createRef`](/docs/create-ref):

```gjs
<button
  type="button"
  {{this.ref}}
  {{on "click" this.toggle}}
  {{motion whileTap=(hash scale=0.9)}}
>
  Toggle
</button>
```

Apply only one `{{motion}}` per element, and don't use it on an element that's already a `<motion.*>` component: both would try to own the same element.

## Options

The modifier's named arguments are the [motion component's args](/docs/motion-component#args), without the `@`.

## Related

- [motion component](/docs/motion-component)
- [Animation](/docs/animation)
- [Gestures](/docs/gestures)

---
title: Coming from React or Vue
description: How Motion for React and Motion for Vue map to ember-motion. A complete table of components, props, hooks and functions, plus the idioms that differ in Ember.
---

# Coming from React or Vue

ember-motion follows Motion for React's API as closely as Ember allows. Prop names, option names, defaults and behaviour are the same, because the engine underneath is the same. What changes is the Ember wrapping: named args instead of props, functions with an owner instead of hooks, modifiers instead of refs.

This page lists every part of Motion's API and its ember-motion equivalent, followed by the differences worth knowing.

## At a glance

```jsx
// Motion for React
import { motion, AnimatePresence } from 'motion/react';

<AnimatePresence>
  {isVisible && (
    <motion.div
      key="modal"
      initial={{ opacity: 0, scale: 0.8 }}
      animate={{ opacity: 1, scale: 1 }}
      exit={{ opacity: 0 }}
      transition={{ type: 'spring', bounce: 0.3 }}
      whileHover={{ scale: 1.05 }}
      onAnimationComplete={() => console.log('done')}
    />
  )}
</AnimatePresence>
```

```gjs
// ember-motion
import { hash } from '@ember/helper';
import { motion, AnimatePresence } from 'ember-motion';

const done = () => console.log('done');

<template>
  <AnimatePresence>
    {{#if @isVisible}}
      <motion.div
        @initial={{hash opacity=0 scale=0.8}}
        @animate={{hash opacity=1 scale=1}}
        @exit={{hash opacity=0}}
        @transition={{hash type="spring" bounce=0.3}}
        @whileHover={{hash scale=1.05}}
        @onAnimationComplete={{done}}
      />
    {{/if}}
  </AnimatePresence>
</template>
```

## Components

| Motion for React                         | ember-motion                                   | Notes |
| ---------------------------------------- | ---------------------------------------------- | ----- |
| `<motion.div>`, `<motion.li>` …          | `<motion.div>`, `<motion.li>` …                | Every HTML and SVG tag. Props become `@args`; HTML attributes pass through. |
| `motion.create(Component)`               | `{{motion}}` modifier on the component          | Any component that spreads `...attributes` can be animated: `<MyCard {{motion animate=(hash x=10)}} />`. See [motion component](/docs/motion-component#animating-your-own-components). |
| `<motion.div as="…">`-style dynamic tags | `<Motion @tag="li">`                          | The generic component; the tag can be dynamic. |
| `ref` + imperative DOM                   | `{{motion}}` modifier                           | Animate existing elements without changing markup. See [`{{motion}}` modifier](/docs/motion-modifier). |
| `<AnimatePresence>`                      | `<AnimatePresence>`                            | `@initial`, `@custom`, `@mode`, `@onExitComplete`, `@anchorX`/`@anchorY`. No `key` needed, see [below](#animatepresence-children). |
| `<LayoutGroup>`                          | `<LayoutGroup>`                                | `@id`, `@inherit`. |
| `<MotionConfig>`                         | `<MotionConfig>`                               | `@transition`, `@reducedMotion`, `@skipAnimations`, `@transformPagePoint`, `@nonce`. |
| `<motion.span>{motionValue}</motion.span>` | `<MotionText @value={{this.value}} />`        | Renders a motion value as text without re-rendering. |
| `<Reorder.Group>` / `<Reorder.Item>`     | `<Reorder.Group>` / `<Reorder.Item>`           | `@values`, `@onReorder`, `@axis`, `@as`; items take `@value`. See [Reorder](/docs/reorder). |
| `<LazyMotion>` / `m`                     | Not needed                                     | Features load on demand and bundlers tree-shake by entry point. |

## Props → named args

Every prop of Motion's `motion` component is a named arg on `<motion.*>` and `<Motion>`, and a named argument of the `{{motion}}` modifier, with the same name.

| Motion for React                                                                 | ember-motion |
| -------------------------------------------------------------------------------- | ------------ |
| `initial`, `animate`, `exit`, `transition`, `variants`                           | `@initial`, `@animate`, `@exit`, `@transition`, `@variants` |
| `style={{ x, opacity: 0.5 }}`                                                    | `@style={{hash x=this.x opacity=0.5}}` |
| `custom`, `inherit`, `transformTemplate`                                         | `@custom`, `@inherit`, `@transformTemplate` |
| `whileHover`, `whileTap`, `whileFocus`, `whileDrag`, `whileInView`               | `@whileHover`, `@whileTap`, `@whileFocus`, `@whileDrag`, `@whileInView` |
| `viewport={{ once: true, amount: 0.5, root: ref }}`                              | `@viewport={{hash once=true amount=0.5 root=this.ref}}` |
| `drag`, `dragConstraints`, `dragElastic`, `dragMomentum`, `dragTransition`, `dragSnapToOrigin`, `dragDirectionLock`, `dragPropagation`, `dragListener`, `dragControls` | Same names as `@args` |
| `layout`, `layoutId`, `layoutDependency`, `layoutScroll`, `layoutRoot`           | `@layout`, `@layoutId`, `@layoutDependency`, `@layoutScroll`, `@layoutRoot` |
| `onAnimationStart`, `onAnimationComplete`, `onUpdate`                            | `@onAnimationStart`, `@onAnimationComplete`, `@onUpdate` |
| `onHoverStart`, `onHoverEnd`                                                     | `@onHoverStart`, `@onHoverEnd` |
| `onTap`, `onTapStart`, `onTapCancel`                                             | `@onTap`, `@onTapStart`, `@onTapCancel` |
| `onPan`, `onPanStart`, `onPanEnd`, `onPanSessionStart`                           | `@onPan`, `@onPanStart`, `@onPanEnd`, `@onPanSessionStart` |
| `onDrag`, `onDragStart`, `onDragEnd`, `onDirectionLock`, `onDragTransitionEnd`   | `@onDrag`, `@onDragStart`, `@onDragEnd`, `@onDirectionLock`, `@onDragTransitionEnd` |
| `onViewportEnter`, `onViewportLeave`                                             | `@onViewportEnter`, `@onViewportLeave` |
| `onLayoutAnimationStart`, `onLayoutAnimationComplete`                            | `@onLayoutAnimationStart`, `@onLayoutAnimationComplete` |
| `className`, `id`, `onClick`, `aria-*` …                                         | Plain attributes and modifiers: `class="…"`, `{{on "click" this.go}}` |

### Motion for Vue

ember-motion also accepts the names Motion for Vue uses:

| Motion for Vue                                  | ember-motion |
| ----------------------------------------------- | ------------ |
| `v-motion` directive                            | `{{motion}}` modifier |
| `:while-press` / `whilePress`                   | `@whilePress` (alias of `@whileTap`) |
| `@press-start`, `@press`, `@press-cancel`       | `@onPressStart`, `@onPress`, `@onPressCancel` (aliases of `@onTapStart`, `@onTap`, `@onTapCancel`) |
| `<motion.div as="li">`                          | `<Motion @tag="li">` |

## Hooks → functions

React hooks become plain functions you call in class fields. Those that subscribe to something (an observer, a frame loop, an event) take a destroyable **owner** first, usually the component (`this`), and clean up when it's destroyed.

| Motion for React                         | ember-motion                                         |
| ---------------------------------------- | ---------------------------------------------------- |
| `useRef()` on a motion element           | `createRef()`, applied as a modifier: `{{this.ref}}` |
| `useMotionValue(0)`                      | `useMotionValue(0, this)` (owner optional)           |
| `useTransform(x, [0, 1], [0, 100])`      | `useTransform(this.x, [0, 1], [0, 100])`             |
| `useSpring(x, options)`                  | `useSpring(this.x, options)`                         |
| `useMotionTemplate`                      | `useMotionTemplate`                                  |
| `useVelocity(x)`                         | `useVelocity(this.x, this)`                          |
| `useTime()`                              | `useTime(this)`                                      |
| `useMotionValueEvent(x, 'change', cb)`   | `useMotionValueEvent(this, this.x, 'change', cb)`    |
| `useScroll({ container, target })`       | `useScroll(this, { container, target })`             |
| `useInView(ref, options)`                | `useInView(this, this.ref, options)` → `.isInView`   |
| `useAnimate()`                           | `useAnimate(this)` → `[scope, animate]`              |
| `useAnimationFrame(cb)`                  | `useAnimationFrame(this, cb)`                        |
| `useAnimationControls()` / `useAnimation()` | `useAnimationControls(this)` / `useAnimation(this)` |
| `useDragControls()`                      | `useDragControls()` or `new DragControls()`          |
| `useReducedMotion()`                     | `useReducedMotion(this)` → `.current`                |
| `useCycle(a, b, c)`                      | `useCycle(a, b, c)` → `.current`, `.cycle()`         |
| Re-render on a motion value change       | `trackedValue(this, this.x)` → `.current` is tracked |
| `usePresence`, `useIsPresent`, `usePresenceData` | Same names; the handle they return is a modifier: `<div {{this.presence}}>`. See [usePresence](/docs/use-presence). |
| `useWillChange`, `useDomEvent`, `useReducedMotionConfig` | Not yet supported. |

The vanilla JavaScript API (`animate`, `scroll`, `inView`, `hover`, `press`, `stagger`, `spring`, `motionValue`, `transform`, `mix`, `frame` …) is re-exported from `ember-motion` unchanged.

## Idioms that differ

### Args are template values

React props are JavaScript objects. In templates, build them with `hash` and `array` from `@ember/helper`:

```jsx
animate={{ x: [0, 100, 0], transition: { duration: 2 } }}
```

```gjs
@animate={{hash x=(array 0 100 0) transition=(hash duration=2)}}
```

You can always pass an object built in JavaScript instead, which is handy for variants and for keys that aren't valid `hash` keys, like CSS variables:

```gjs
const target = { '--accent': '#ff5a1f', x: 100 };

<template><motion.div @animate={{target}} /></template>
```

Tracked state replaces re-rendering: when a tracked property read inside an arg changes, ember-motion receives the new value and animates. There's no dependency array to maintain.

Callbacks are functions passed as args. Use arrow-function class fields (or `fn`) so `this` is bound:

```gjs
done = () => (this.status = 'complete');

<template><motion.div @onAnimationComplete={{this.done}} /></template>
```

### Hooks take an owner

React ties a hook to the component calling it. In Ember the equivalent is a destroyable owner. Call ember-motion's functions in class fields and pass `this`:

```gts
import Component from '@glimmer/component';
import { useScroll, useTransform } from 'ember-motion';

export default class Header extends Component {
  scroll = useScroll(this);
  opacity = useTransform(this.scroll.scrollYProgress, [0, 0.2], [1, 0]);
}
```

Functions that create a derived value but don't subscribe to anything outside it (`useTransform`, `useSpring`, `useMotionTemplate`) need no owner.

### Refs are modifiers

`createRef()` returns a `{ current }` object, exactly what Motion expects for `dragConstraints`, `viewport.root` or `useScroll`'s `container`. It's also a modifier, so you attach it by applying it to an element:

```gts
area = createRef();

<template>
  <div {{this.area}}>
    <motion.div @drag={{true}} @dragConstraints={{this.area}} />
  </div>
</template>
```

### Motion values render with `<MotionText>`

In React you can render a motion value as a child and it updates without re-rendering. In Ember use `<MotionText>`:

```gjs
<motion.span><MotionText @value={{this.rounded}} /></motion.span>
```

Motion values passed to `@style` update the element directly, as in React: `@style={{hash x=this.x}}`.

### `AnimatePresence` children

React identifies `AnimatePresence`'s children by `key`. Ember has no keys on elements, so `<AnimatePresence>` tracks the **top-level nodes in its block** instead. Whatever an `{{#if}}` or `{{#each}}` directly inside it renders (an element, or a component's root element) is one child. When it's removed, every motion element inside it runs its `@exit` before it leaves the DOM.

```gjs
<AnimatePresence>
  {{#each this.items key="id" as |item|}}
    <motion.li @exit={{hash opacity=0}}>{{item.label}}</motion.li>
  {{/each}}
</AnimatePresence>
```

To make an element exit and a new one enter in its place (React's "change the `key`" pattern), render it from a keyed `{{#each}}` over a one-item array, or from `{{#if}}` / `{{else}}` branches.

### SSR and `initial`

As in React, `@initial` sets an element's values when it first mounts. Because modifiers only run in the browser, server-rendered markup (FastBoot) doesn't include those values: give elements their starting styles in CSS if they must not flash before the app boots.

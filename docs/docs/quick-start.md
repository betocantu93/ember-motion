---
title: Quick start
description: A five-minute tour of ember-motion. Your first animation, enter animations, gestures, exit animations, layout animations and scroll animations.
---

# Quick start

This page is a fast tour of what ember-motion can do. Each section links to a full guide. If you haven't installed it yet, start with [Installation](/docs/installation).

## Your first animation

Everything starts with a `motion` component. There's one for every HTML and SVG element: `<motion.div>`, `<motion.button>`, `<motion.li>`, `<motion.circle>` and so on. They render exactly the element you'd expect, plus superpowers.

Pass the values you want to `@animate`:

<EmberDemo name="quick-start/first-animation" title="rotate: 360" height="240px">

<<< @/demos/quick-start/first-animation.gts

</EmberDemo>

When any value in `@animate` changes, the element animates to it. Because args are autotracked, that's just a tracked property:

```gjs
<motion.div @animate={{hash x=this.x}} />
```

Transforms (`x`, `y`, `scale`, `rotate` …) can be animated independently of each other, and colours, sizes, filters, shadows and CSS variables work too. Read more in [Animation](/docs/animation).

### Transitions

By default, physical values like `x` and `scale` animate with a spring, and visual values like `opacity` and `color` with a tween. Change how any animation behaves with `@transition`:

```gjs
<motion.div
  @animate={{hash x=100}}
  @transition={{hash type="spring" bounce=0.4 visualDuration=0.5}}
/>
```

See [Transitions](/docs/transitions) for every option.

## Enter animations

When an element first renders, it animates from its CSS (or `@initial`) to `@animate`:

<EmberDemo name="quick-start/enter" title="Enter animation" height="240px">

<<< @/demos/quick-start/enter.gts

</EmberDemo>

Set `@initial={{false}}` to skip the enter animation and render straight at `@animate`.

## Gestures

`@whileHover`, `@whileTap`, `@whileFocus`, `@whileDrag` and `@whileInView` animate an element while a gesture is active, then back again when it ends. Add `@drag` to make an element draggable:

<EmberDemo name="quick-start/gestures" title="Hover, tap and drag" height="260px">

<<< @/demos/quick-start/gestures.gts

</EmberDemo>

Learn more in [Gestures](/docs/gestures).

## Exit animations

Glimmer removes elements from the DOM straight away. Wrap them in `<AnimatePresence>` and they'll animate to `@exit` first:

<EmberDemo name="quick-start/exit" title="AnimatePresence" height="280px">

<<< @/demos/quick-start/exit.gts

</EmberDemo>

Read [Exit animations](/docs/exit-animations) for the details.

## Layout animations

Add `@layout` and an element animates whenever its size or position changes after a render, even for properties CSS can't animate, like `justify-content`:

<EmberDemo name="quick-start/layout" title="Layout animation" height="220px">

<<< @/demos/quick-start/layout.gts

</EmberDemo>

Give two different elements the same `@layoutId` and Motion animates between them as one replaces the other. See [Layout animations](/docs/layout-animations).

## Scroll animations

`@whileInView` animates an element when it scrolls into view. Here the demo scrolls inside its own container, so `@viewport` points at it with a [ref](/docs/create-ref):

<EmberDemo name="quick-start/scroll" title="Scroll-triggered" height="320px">

<<< @/demos/quick-start/scroll.gts

</EmberDemo>

For effects tied directly to scroll position, like progress bars and parallax, use [`useScroll`](/docs/use-scroll). Both are covered in [Scroll animations](/docs/scroll-animations).

## Where next?

- **Orchestrate** whole trees of elements with [variants](/docs/variants).
- **Animate SVG** paths and attributes with [SVG animation](/docs/svg-animation).
- **Keep your markup** and use the [`{{motion}}` modifier](/docs/motion-modifier).
- **Know Motion already?** Read [Coming from React or Vue](/docs/coming-from-react).

---
title: Layout & UI
description: Shared element transitions, layout animations and exit animations, put to work in real interface patterns built with ember-motion.
---

# Layout & UI

Interface patterns you'd reach for in a real app, each built from a few layout and presence primitives. Every example is live; its full source is underneath.

## Card to detail

Each card shares a `@layoutId` with the detail panel, and so do its artwork and title, so opening a card morphs all three into place. [AnimatePresence](/docs/animate-presence) keeps the panel mounted long enough to morph back. See [layout animations](/docs/layout-animations).

<EmberDemo name="examples/layout/card-expand" title="Card to detail" height="480px">

<<< @/demos/examples/layout/card-expand.gts

</EmberDemo>

## Morphing pill

One pill, four shapes. The pill has `@layout`, so it springs to whatever size its content needs, while `popLayout` cross-fades the old content out. The countdown runs on [useTime](/docs/use-time) and [useTransform](/docs/use-transform), and never re-renders the component.

<EmberDemo name="examples/layout/morph-pill" title="Morphing pill" height="330px">

<<< @/demos/examples/layout/morph-pill.gts

</EmberDemo>

## Kanban board

Drag a card onto another column, or use its arrows. A task is rendered by whichever column owns it, and a shared `@layoutId` turns "destroyed here, created there" into one card flying across. It combines [drag](/docs/gestures) with [layout animations](/docs/layout-animations).

<EmberDemo name="examples/layout/kanban" title="Kanban board" height="480px">

<<< @/demos/examples/layout/kanban.gts

</EmberDemo>

## Command palette

A single highlight with a `@layoutId` follows the selection as you press the arrow keys or move the mouse. Rows have `@layout` inside a `popLayout` [AnimatePresence](/docs/animate-presence), so typing reflows the list.

<EmberDemo name="examples/layout/command-palette" title="Command palette" height="480px">

<<< @/demos/examples/layout/command-palette.gts

</EmberDemo>

## Shuffle grid

Every tile has `@layout`, so reordering the array is all it takes for the tiles to fly to their new cells. Filter by colour and `popLayout` pops the removed tiles out of the flow, letting the rest close the gap.

<EmberDemo name="examples/layout/shuffle-grid" title="Shuffle grid" height="530px">

<<< @/demos/examples/layout/shuffle-grid.gts

</EmberDemo>

## Toast stack

Hover the stack to fan it out, then swipe a toast away or close it. Each toast's `@animate` target is computed from its place in the stack, [drag](/docs/gestures) handles the swipe, and [AnimatePresence](/docs/animate-presence) passes the swipe direction to the exit through `@custom`.

<EmberDemo name="examples/layout/toast-stack" title="Toast stack" height="480px">

<<< @/demos/examples/layout/toast-stack.gts

</EmberDemo>

## Animated tabs

The pill behind the active tab is one element with a `@layoutId`, so it glides from tab to tab. The panel uses `@mode="wait"` and dynamic [variants](/docs/variants) to slide in from the side you're heading to.

<EmberDemo name="examples/layout/tabs" title="Animated tabs" height="320px">

<<< @/demos/examples/layout/tabs.gts

</EmberDemo>

## Multi-step form

Steps slide by direction with `@mode="wait"` and `@custom`. The active ring, the selected option and the switches are all layout animations, and the final tick draws itself with `pathLength`.

<EmberDemo name="examples/layout/stepper" title="Multi-step form" height="420px">

<<< @/demos/examples/layout/stepper.gts

</EmberDemo>

## Accordion

Answers animate between `height: 0` and `height: "auto"`, with no measuring on your side. [Variants](/docs/variants) stagger the lines in, and springs make it safe to interrupt halfway.

<EmberDemo name="examples/layout/accordion" title="Accordion" height="400px">

<<< @/demos/examples/layout/accordion.gts

</EmberDemo>

---
title: Scroll, SVG & text
description: "Showcase examples for ember-motion: scroll-linked parallax and galleries, self-drawing and morphing SVG, split-text reveals, odometers, marquees and orbits."
---

# Scroll, SVG & text

Scroll-driven scenes, SVG that draws and morphs, and type that moves. The scroll examples scroll inside their own panel, so put your pointer over one and scroll.

## Parallax sunset

One [`useScroll`](/docs/use-scroll) on the panel drives the whole scene. Each layer maps `scrollYProgress` to its own distance with [`useTransform`](/docs/use-transform), the sky is two interpolated colors joined by [`useMotionTemplate`](/docs/use-motion-template), and the progress bar and percentage trail behind through [`useSpring`](/docs/use-spring).

<EmberDemo name="examples/scroll-svg-text/parallax" title="Parallax sunset" height="400px">

<<< @/demos/examples/scroll-svg-text/parallax.gts

</EmberDemo>

## Horizontal scroll gallery

Scrolling down moves the cards sideways: a `position: sticky` viewport stays put while a tall track scrolls, and the strip's `x` is the progress times its overflow. [`useVelocity`](/docs/use-velocity) on `scrollY` makes the cards lean with your scroll speed, and [`MotionText`](/docs/motion-text) renders the counter without re-rendering.

<EmberDemo name="examples/scroll-svg-text/horizontal-gallery" title="Horizontal scroll gallery" height="400px">

<<< @/demos/examples/scroll-svg-text/horizontal-gallery.gts

</EmberDemo>

## Scroll timeline

Scroll-linked and scroll-triggered animation side by side. The trail's `pathLength` is bound to the panel's scroll progress, while each stop uses `@whileInView` with `@viewport` rooted on the panel to switch [variants](/docs/variants) and stagger its children. See [scroll animations](/docs/scroll-animations).

<EmberDemo name="examples/scroll-svg-text/scroll-timeline" title="Scroll timeline" height="420px">

<<< @/demos/examples/scroll-svg-text/scroll-timeline.gts

</EmberDemo>

## Line drawing

An illustration that draws itself, stroke by stroke. Each path animates `pathLength` from 0 to 1 with a dynamic variant, and `@custom` sets its place in the queue. See [SVG animation](/docs/svg-animation).

<EmberDemo name="examples/scroll-svg-text/line-drawing" title="Line drawing" height="400px">

<<< @/demos/examples/scroll-svg-text/line-drawing.gts

</EmberDemo>

## Morphing shapes

Motion tweens between path strings that share the same commands, so every shape is traced with the same number of points and morphing is one `@animate` of `d`. A [spring](/docs/transitions) on `d` gives the wobble as it settles. Click the shape or pick one.

<EmberDemo name="examples/scroll-svg-text/morph" title="Morphing shapes" height="380px">

<<< @/demos/examples/scroll-svg-text/morph.gts

</EmberDemo>

## Split-text reveal

The headline is split into letters that flip up in 3D, staggered by the parent's [variants](/docs/variants), and leave through [`AnimatePresence`](/docs/animate-presence) in `wait` mode. The typewriter underneath is a single number animated with [`animate`](/docs/animate), sliced into text by `useTransform`.

<EmberDemo name="examples/scroll-svg-text/split-text" title="Split-text reveal" height="320px">

<<< @/demos/examples/scroll-svg-text/split-text.gts

</EmberDemo>

## Odometer and progress ring

Rolling digits: each one is a column of 0 to 9 sprung to `y = -digit * 10%`, with heavier springs for higher places so the wheels settle in turn. The ring's `pathLength` and its label both read one [`useSpring`](/docs/use-spring) value.

<EmberDemo name="examples/scroll-svg-text/odometer" title="Odometer and progress ring" height="320px">

<<< @/demos/examples/scroll-svg-text/odometer.gts

</EmberDemo>

## Velocity marquee

An endless marquee built with [`useAnimationFrame`](/docs/use-animation-frame) and `wrap`. Scroll velocity from [`useVelocity`](/docs/use-velocity), smoothed by a spring, speeds it up, flips its direction and skews the type.

<EmberDemo name="examples/scroll-svg-text/marquee" title="Velocity marquee" height="360px">

<<< @/demos/examples/scroll-svg-text/marquee.gts

</EmberDemo>

## Orbits

A tiny solar system on a clock you can slow down. One motion value accumulates time each frame, scaled by a sprung speed; every planet derives `x`, `y`, `scale` and `zIndex` from it with [`useTransform`](/docs/use-transform), so planets pass behind the sun. Compare with [`useTime`](/docs/use-time), which always runs at full speed.

<EmberDemo name="examples/scroll-svg-text/orbit" title="Orbits" height="360px">

<<< @/demos/examples/scroll-svg-text/orbit.gts

</EmberDemo>

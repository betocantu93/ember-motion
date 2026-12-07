---
title: Gestures & physics
description: Live ember-motion examples built on pointer gestures and springs. A magnifying dock, a 3D tilt card, a swipe deck, a gooey cursor, magnetic buttons, pull to refresh and more, each with its full source.
---

# Gestures & physics

Hover, press and drag examples where motion values and springs do the work, so everything follows your pointer without re-rendering. They are best with a mouse or trackpad; the drag examples work with touch too.

## Magnifying dock

The pointer's x position lives in a single motion value. Each icon derives its distance from it with [useTransform](/docs/use-transform), maps that distance to a size, and smooths the result with [useSpring](/docs/use-spring), so nothing re-renders while the pointer moves. Click an icon and `animate()` makes it hop.

<EmberDemo name="examples/gestures/dock" title="Magnifying dock" height="340px">

<<< @/demos/examples/gestures/dock.gts

</EmberDemo>

## 3D tilt card

The pointer position is sprung with [useSpring](/docs/use-spring) and mapped to `rotateX` and `rotateY` with [useTransform](/docs/use-transform). The glare's `radial-gradient` and the shadow are strings built by [useMotionTemplate](/docs/use-motion-template) from the same two values, and layers at different `translateZ` depths give the parallax.

<EmberDemo name="examples/gestures/tilt-card" title="3D tilt card" height="340px">

<<< @/demos/examples/gestures/tilt-card.gts

</EmberDemo>

## Swipe deck

Drag the top card, or use the buttons. Its x motion value drives the rotation and the stamps through [useTransform](/docs/use-transform). Past a threshold the card is removed, and [AnimatePresence](/docs/animate-presence) passes the swipe direction to its exit variant as `@custom` while the cards behind spring forward.

<EmberDemo name="examples/gestures/swipe-deck" title="Swipe deck" height="440px">

<<< @/demos/examples/gestures/swipe-deck.gts

</EmberDemo>

## Spring playground

`@dragSnapToOrigin` sends the ball home when you let go, and the sliders feed that spring through `@dragTransition`. Try a low damping for a wobble, or a high one for a dead stop. The elastic band is a div whose width and angle are [transformed](/docs/use-transform) from the ball's x and y. See [Gestures](/docs/gestures) for every drag option.

<EmberDemo name="examples/gestures/spring-playground" title="Spring playground" height="340px">

<<< @/demos/examples/gestures/spring-playground.gts

</EmberDemo>

## Gooey cursor

Three blobs follow the pointer on [springs](/docs/use-spring) of different stiffness, and an SVG filter fuses them into one. [useVelocity](/docs/use-velocity) gives the leading blob's speed and heading, which stretch it along its direction of travel.

<EmberDemo name="examples/gestures/gooey-cursor" title="Gooey cursor" height="380px">

<<< @/demos/examples/gestures/gooey-cursor.gts

</EmberDemo>

## Magnetic buttons

Each button sits inside a slightly larger zone. While the pointer is in it, two [useSpring](/docs/use-spring) values pull the button toward the pointer, and the label moves a little further for parallax. Leaving sets them back to zero, and an underdamped spring does the rest.

<EmberDemo name="examples/gestures/magnetic-buttons" title="Magnetic buttons" height="320px">

<<< @/demos/examples/gestures/magnetic-buttons.gts

</EmberDemo>

## Pull to refresh

The feed drags on y with `@dragConstraints` and a one-sided `@dragElastic`, which is what gives the rubber band resistance. Its y motion value turns the arrow through [useTransform](/docs/use-transform), [trackedValue](/docs/tracked-value) brings it into the template for the status text, and `animate()` holds the feed open while the refresh runs.

<EmberDemo name="examples/gestures/pull-to-refresh" title="Pull to refresh" height="430px">

<<< @/demos/examples/gestures/pull-to-refresh.gts

</EmberDemo>

## Drag to trash

`@onDrag` hit-tests the pointer against the bin, which lifts its lid, and `@whileDrag` shrinks the file to fit. Drop it there and [AnimatePresence](/docs/animate-presence) plays its exit while `@layout` closes the gap; drop it anywhere else and it springs home.

<EmberDemo name="examples/gestures/drag-to-trash" title="Drag to trash" height="340px">

<<< @/demos/examples/gestures/drag-to-trash.gts

</EmberDemo>

## Micro-interactions

Small controls with some weight to them: `@whileHover` and `@whileTap` for the [press states](/docs/gestures), a `@layout` knob on the switch, a tick drawn with `pathLength`, and a burst of sparks fired by [useAnimate](/docs/use-animate) with [stagger](/docs/stagger).

<EmberDemo name="examples/gestures/micro-interactions" title="Micro-interactions" height="280px">

<<< @/demos/examples/gestures/micro-interactions.gts

</EmberDemo>

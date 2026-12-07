---
title: Gestures
description: Animate on hover, tap/press, focus, drag and in-view with ember-motion's while* args, and listen to gesture events like onTap, onHoverStart and onPan.
---

# Gestures

ember-motion extends Ember's event system with gesture recognisers that understand pointers, touch and keyboard. Each gesture has a `@while*` arg that animates an element while the gesture is active, and event callbacks for responding to it.

<EmberDemo name="gestures/hover-tap" title="whileHover and whileTap" height="220px">

<<< @/demos/gestures/hover-tap.gts

</EmberDemo>

## Animation args

| Arg | Active while |
| --- | ------------ |
| `@whileHover` | A mouse or pen pointer is over the element. |
| `@whileTap` / `@whilePress` | The element is pressed, until the press ends or is cancelled. |
| `@whileFocus` | The element has focus. |
| `@whileDrag` | The element is being dragged. |
| `@whileInView` | The element is within the viewport (or `@viewport` root). |

Each takes a target or a [variant label](/docs/variants). When the gesture ends, values animate back to whatever they'd otherwise be: the `@animate` target, or the values the element had before.

```gjs
<motion.button
  @whileHover={{hash scale=1.2 transition=(hash duration=0.2)}}
  @whileTap={{hash scale=0.9}}
/>
```

Gestures that are active at the same time combine. If two set the same value, the later one in this order wins: `@animate`, `@whileInView`, `@whileFocus`, `@whileHover`, `@whileTap`, `@whileDrag`.

## Hover

Hover gestures respond to mouse and pen pointers only. Touch devices emulate `mouseenter` after a tap, which would leave elements stuck in their hover state; Motion filters those events out.

| Arg | Description |
| --- | ----------- |
| `@whileHover` | Target or label to animate to while hovered. |
| `@onHoverStart` | `(event: PointerEvent) => void`. Called when hover starts. |
| `@onHoverEnd` | `(event: PointerEvent) => void`. Called when hover ends. |

## Tap

The tap (or press) gesture recognises the primary pointer pressing and releasing on the same element. A press that's released outside the element is cancelled.

<EmberDemo name="gestures/tap-events" title="Hover and tap events" height="300px">

<<< @/demos/gestures/tap-events.gts

</EmberDemo>

| Arg | Description |
| --- | ----------- |
| `@whileTap` | Target or label to animate to while pressed. `@whilePress` is an alias. |
| `@onTapStart` | `(event, info) => void`. Called when the press starts. Alias: `@onPressStart`. |
| `@onTap` | `(event, info) => void`. Called when the press ends successfully on the element. Alias: `@onPress`. |
| `@onTapCancel` | `(event, info) => void`. Called when the press ends outside the element. Alias: `@onPressCancel`. |

`info.point` holds the pointer's `x` and `y` relative to the page.

### Keyboard accessibility

Elements with tap args are keyboard accessible. Motion makes them focusable (`tabindex="0"` is added if the element doesn't have one) and treats <kbd>Enter</kbd> on the focused element like a press: `@whileTap` animates while it's held, and `@onTap` fires when it's released. Native buttons and links work as you'd expect.

### Double tap, long press and repeat

`@tap` configures what counts as a successful tap. `@whileTap` and `@onTapStart` still start on the first press; `@onTap` only fires once the gesture completes:

```gjs
{{! Double tap }}
<motion.div @tap={{hash count=2}} @onTap={{this.like}} />

{{! Long press: hold for half a second }}
<motion.div @tap={{hash hold=0.5}} @whileTap={{hash scale=0.9}} @onTap={{this.openMenu}} />

{{! Stepper: onTap fires every 0.1s while held }}
<motion.button @tap={{hash repeat=0.1}} @onTap={{this.increment}}>+</motion.button>
```

| Option | Type | Default | Description |
| ------ | ---- | ------- | ----------- |
| `count` | `number` | `1` | Quick, consecutive presses needed. |
| `countTimeout` | `number` | `0.3` | Maximum seconds between presses. |
| `hold` | `number` | `0` | Seconds the final press must be held. |
| `repeat` | `number` | | While held, fire `@onTap` every `repeat` seconds. |

### Propagation

Gestures propagate: pressing a motion element also presses its motion ancestors with tap args. To keep a child's tap to itself, set `@propagate`:

```gjs
<motion.div @whileTap={{hash scale=0.95}} @onTap={{this.openCard}}>
  <motion.button @propagate={{hash tap=false}} @onTap={{this.like}}>Like</motion.button>
</motion.div>
```

## Focus

`@whileFocus` follows the same rules as the CSS `:focus-visible` selector: it applies when the element is focused with the keyboard, or when it's an element (like a text input) that always shows focus.

<EmberDemo name="gestures/focus" title="whileFocus" height="240px">

<<< @/demos/gestures/focus.gts

</EmberDemo>

## Pan

The pan gesture recognises a pointer pressing down on an element and moving more than 3 pixels. It ends when the pointer is released.

<EmberDemo name="gestures/pan" title="onPan" height="320px">

<<< @/demos/gestures/pan.gts

</EmberDemo>

| Arg | Description |
| --- | ----------- |
| `@onPanSessionStart` | `(event, info) => void`. The pointer pressed, before the pan threshold. |
| `@onPanStart` | `(event, info) => void`. The pointer moved past the threshold. |
| `@onPan` | `(event, info) => void`. The pointer moved. |
| `@onPanEnd` | `(event, info) => void`. The pointer was released. |

Pan `info` has four `{ x, y }` points: `point` (relative to the page), `delta` (since the last event), `offset` (since the pan started) and `velocity`.

::: tip
For pan gestures to work with touch input, disable the browser's own touch scrolling on the element in the panned direction, e.g. `touch-action: none` or `touch-action: pan-y` for a horizontal pan.
:::

## Drag

`@drag` makes an element draggable. Set it to `true` for both axes, or `"x"` / `"y"` to lock to one. On release, the element carries its momentum with an [inertia](/docs/transitions#inertia) animation.

<EmberDemo name="gestures/drag" title="Drag" height="260px">

<<< @/demos/gestures/drag.gts

</EmberDemo>

### Constraints

`@dragConstraints` limits where the element can be dragged. Pass an object of pixel distances from its starting position (`top`, `left`, `right`, `bottom`), or a [ref](/docs/create-ref) to another element whose bounds it must stay within:

<EmberDemo name="gestures/drag-constraints" title="Constrained to a ref" height="300px">

<<< @/demos/gestures/drag-constraints.gts

</EmberDemo>

`@dragElastic` sets how far the element can be pulled past its constraints, from `0` (not at all) to `1` (freely). It defaults to `0.5`.

### Direction locking

With `@dragDirectionLock={{true}}`, a drag locks to whichever axis it first moves along. `@onDirectionLock` is called with `"x"` or `"y"` when it locks.

### Momentum and snapping

| Arg | Type | Default | Description |
| --- | ---- | ------- | ----------- |
| `@drag` | `boolean \| "x" \| "y"` | `false` | Enable dragging. |
| `@whileDrag` | Target or label | | Animate while dragging. |
| `@dragConstraints` | `{ top, left, right, bottom } \| ElementRef` | | Limit the draggable area. |
| `@dragElastic` | `number \| { top, left, right, bottom }` | `0.5` | How far past constraints the element can be pulled. |
| `@dragMomentum` | `boolean` | `true` | Carry momentum after release. |
| `@dragTransition` | Inertia options | | Configure the release animation (`power`, `timeConstant`, `bounceStiffness`, `bounceDamping` …). |
| `@dragSnapToOrigin` | `boolean` | `false` | Animate back to the starting position on release. |
| `@dragDirectionLock` | `boolean` | `false` | Lock to the first axis moved along. |
| `@dragPropagation` | `boolean` | `false` | Let drags start on parent draggable elements too. |
| `@dragListener` | `boolean` | `true` | Set to `false` to only start dragging with `@dragControls`. |
| `@dragControls` | `DragControls` | | Start a drag from another element. See [useDragControls](/docs/use-drag-controls). |

### Drag events

| Arg | Description |
| --- | ----------- |
| `@onDragStart` | `(event, info) => void`. Dragging started. |
| `@onDrag` | `(event, info) => void`. The element was dragged. |
| `@onDragEnd` | `(event, info) => void`. Dragging ended. |
| `@onDirectionLock` | `(axis: "x" \| "y") => void`. The drag locked to an axis. |
| `@onDragTransitionEnd` | `() => void`. The release (momentum) animation finished. |

`info` is the same as for [pan](#pan). To read the dragged element's position, use motion values in `@style`: see [Motion values](/docs/motion-value).

## In view

`@whileInView` animates an element while it's inside the viewport. `@viewport` configures how that's detected.

<EmberDemo name="gestures/in-view" title="whileInView in a scroll container" height="320px">

<<< @/demos/gestures/in-view.gts

</EmberDemo>

| Option | Type | Default | Description |
| ------ | ---- | ------- | ----------- |
| `once` | `boolean` | `false` | Only animate the first time the element enters. |
| `root` | `ElementRef` | Window | A ref to a scrollable ancestor to use as the viewport. |
| `margin` | `string` | `"0px"` | Grow or shrink the viewport, like CSS margin: `"0px 0px -100px 0px"`. |
| `amount` | `"some" \| "all" \| number` | `"some"` | How much of the element must be visible to count as in view. |

`@onViewportEnter` and `@onViewportLeave` are called with the `IntersectionObserverEntry` as the element enters and leaves. For a tracked boolean you can use in templates, see [`useInView`](/docs/use-in-view). More scroll techniques are in [Scroll animations](/docs/scroll-animations).

## Related

- [Variants](/docs/variants): drive gestures on children with labels.
- [`hover` & `press`](/docs/hover-press): the vanilla gesture functions.
- [`useDragControls`](/docs/use-drag-controls)

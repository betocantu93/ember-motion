---
title: motion component
description: Reference for ember-motion's motion components, <motion.div> and every other HTML and SVG element, and the generic <Motion @tag> component. Every argument, grouped by feature.
---

# motion component

`motion` components are the core of ember-motion. There's one for every HTML and SVG element (`<motion.div>`, `<motion.a>`, `<motion.ul>`, `<motion.circle>` …), and each renders exactly that element, with animation, gesture and layout superpowers driven by `@args`.

<EmberDemo name="motion-component/elements" title="motion components" height="240px">

<<< @/demos/motion-component/elements.gts

</EmberDemo>

## Usage

Import `motion` and use any element as a property of it:

```gjs
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <motion.ul @animate={{hash opacity=1}}>
    <motion.li @whileHover={{hash x=10}}>Item</motion.li>
  </motion.ul>
</template>
```

Components are created on first use and cached, so `motion.li` is the same component every time.

### Attributes, modifiers and blocks

A motion component behaves like the element it renders. HTML attributes (`class`, `id`, `href`, `aria-*`, `style` …) are passed through with `...attributes`, modifiers like `{{on}}` are applied to the element, and the block becomes its content:

```gjs
<motion.button
  type="button"
  class="btn"
  aria-label="Save"
  {{on "click" this.save}}
  @whileTap={{hash scale=0.9}}
>
  Save
</motion.button>
```

Values Motion animates are written to the element's inline styles, so avoid setting the same properties in a `style` attribute: use `@style` (or `@initial`) for those.

### SVG

SVG elements work the same way. Render them inside an `<svg>` or `<motion.svg>`:

```gjs
<svg viewBox="0 0 100 100">
  <motion.circle cx="50" cy="50" @animate={{hash r=40}} />
</svg>
```

See [SVG animation](/docs/svg-animation) for line drawing and attribute animation.

### `<Motion @tag>`

`<Motion>` is the generic component behind `motion.*`. Pass the element's tag with `@tag` (it defaults to `"div"`). Use it when the tag is dynamic:

```gjs
import { Motion } from 'ember-motion';

<template>
  <Motion @tag={{if @ordered "ol" "ul"}} @animate={{hash opacity=1}}>
    {{yield}}
  </Motion>
</template>
```

`<Motion>` accepts every arg listed on this page.

## Animating your own components

Motion for React wraps custom components with `motion.create()`. In Ember you don't need a wrapper: any component that spreads `...attributes` onto an element can be animated by applying the [`{{motion}}` modifier](/docs/motion-modifier) to it, because modifiers on a component invocation are forwarded to the element with `...attributes`:

<EmberDemo name="motion-component/own-component" title="Animating a component that spreads ...attributes" height="200px">

<<< @/demos/motion-component/own-component.gts

</EmberDemo>

The modifier takes the same options as the args below, without the `@`. To animate a specific element inside a component from the outside, have the component accept args and pass them to a `motion` element itself:

```gjs
// card.gjs
<template>
  <motion.article class="card" @animate={{@animate}} @whileHover={{@whileHover}} ...attributes>
    {{yield}}
  </motion.article>
</template>
```

## Args

### Animation

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@initial` | `Target \| string \| string[] \| false` | | Values (or variant labels) the element starts with. `false` starts it at `@animate`, skipping the enter animation. |
| `@animate` | `Target \| string \| string[] \| AnimationControls` | | Values (or variant labels) to animate to. Changes animate automatically. Also accepts controls from [`useAnimationControls`](/docs/use-animation-controls). |
| `@exit` | `Target \| string \| string[]` | | Values (or labels) to animate to before removal, inside [`<AnimatePresence>`](/docs/animate-presence). |
| `@style` | `{ [key]: value \| MotionValue }` | | Styles, including independent transforms (`x`, `scale` …), CSS variables and [motion values](/docs/motion-value). Motion values update the element without re-rendering. |
| `@onUpdate` | `(latest: { [key]: value }) => void` | | Called every frame an animated value changes, with the latest values. |
| `@onAnimationStart` | `(definition) => void` | | Called when an `@animate` animation starts. |
| `@onAnimationComplete` | `(definition) => void` | | Called when an `@animate` animation finishes. |

A `Target` is an object of values to animate (built with `hash` or in JavaScript). It can include a `transition` and `transitionEnd`. See [Animation](/docs/animation).

### Transition

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@transition` | `Transition` | Depends on the value | The default transition for this element's animations. Can contain value-specific transitions, and `layout` for layout animations. See [Transitions](/docs/transitions). |

### Variants

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@variants` | `{ [label]: Target \| (custom, current, velocity) => Target }` | | Named targets, referred to by label in `@initial`, `@animate`, `@exit` and `@while*`. |
| `@custom` | `unknown` | | Passed to dynamic variants. |
| `@inherit` | `boolean` | `true` | Set to `false` to stop inheriting variant labels from the parent. |

See [Variants](/docs/variants).

### Hover

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@whileHover` | `Target \| string` | | Animate while a mouse or pen hovers the element. |
| `@onHoverStart` | `(event: PointerEvent) => void` | | Hover started. |
| `@onHoverEnd` | `(event: PointerEvent) => void` | | Hover ended. |

### Tap

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@whileTap` | `Target \| string` | | Animate while pressed. Alias: `@whilePress`. |
| `@onTapStart` | `(event, info) => void` | | Press started. Alias: `@onPressStart`. |
| `@onTap` | `(event, info) => void` | | Press ended on the element. Alias: `@onPress`. |
| `@onTapCancel` | `(event, info) => void` | | Press ended outside the element. Alias: `@onPressCancel`. |
| `@tap` | `{ count, countTimeout, hold, repeat }` | | Require a double tap, a long press, or repeat while held. |
| `@propagate` | `{ tap: boolean }` | `{ tap: true }` | Set `tap` to `false` to stop this element's presses from also pressing its motion ancestors. |

Elements with tap args are made focusable and respond to <kbd>Enter</kbd>. See [Gestures](/docs/gestures#tap).

### Focus

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@whileFocus` | `Target \| string` | | Animate while focused (following `:focus-visible` rules). |

### Pan

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@onPanSessionStart` | `(event, info) => void` | | Pointer pressed, before the pan threshold. |
| `@onPanStart` | `(event, info) => void` | | Pan started (moved 3px). |
| `@onPan` | `(event, info) => void` | | Pointer moved. `info` has `point`, `delta`, `offset` and `velocity`. |
| `@onPanEnd` | `(event, info) => void` | | Pan ended. |

### Drag

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@drag` | `boolean \| "x" \| "y"` | `false` | Make the element draggable, on both axes or one. |
| `@whileDrag` | `Target \| string` | | Animate while dragging. |
| `@dragConstraints` | `{ top, left, right, bottom } \| ElementRef` | | Pixel limits from the starting position, or a [ref](/docs/create-ref) to a bounding element. |
| `@dragElastic` | `number \| { top, left, right, bottom }` | `0.5` | Movement allowed past constraints, from `0` to `1`. |
| `@dragMomentum` | `boolean` | `true` | Carry momentum after release. |
| `@dragTransition` | `InertiaOptions` | | Configure the release animation. |
| `@dragSnapToOrigin` | `boolean` | `false` | Return to the starting position on release. |
| `@dragDirectionLock` | `boolean` | `false` | Lock to the first axis dragged along. |
| `@dragPropagation` | `boolean` | `false` | Allow drags to start on draggable ancestors too. |
| `@dragListener` | `boolean` | `true` | Set to `false` to only start dragging via `@dragControls`. |
| `@dragControls` | `DragControls` | | Start dragging from other elements. See [useDragControls](/docs/use-drag-controls). |
| `@onDragStart` | `(event, info) => void` | | Drag started. |
| `@onDrag` | `(event, info) => void` | | Element dragged. |
| `@onDragEnd` | `(event, info) => void` | | Drag ended. |
| `@onDirectionLock` | `(axis: "x" \| "y") => void` | | Drag locked to an axis. |
| `@onDragTransitionEnd` | `() => void` | | Release animation finished. |

### In view

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@whileInView` | `Target \| string` | | Animate while the element is in the viewport. |
| `@viewport` | `{ once, root, margin, amount }` | | How the viewport is detected. See [Scroll animations](/docs/scroll-animations#viewport-options). |
| `@onViewportEnter` | `(entry: IntersectionObserverEntry) => void` | | Element entered the viewport. |
| `@onViewportLeave` | `(entry: IntersectionObserverEntry) => void` | | Element left the viewport. |

### Layout

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@layout` | `boolean \| "position" \| "size" \| "preserve-aspect" \| "x" \| "y"` | `false` | Animate layout changes caused by re-rendering. |
| `@layoutId` | `string` | | Animate between elements sharing this id. |
| `@layoutDependency` | `unknown` | | Only measure layout when this value changes. |
| `@layoutCrossfade` | `boolean` | `true` | Crossfade between shared `@layoutId` elements. |
| `@layoutScroll` | `boolean` | `false` | Account for this element's scroll offset in layout measurements. |
| `@layoutRoot` | `boolean` | `false` | Measure children relative to this fixed or sticky element. |
| `@layoutAnchor` | `{ x, y } \| false` | `{ x: 0, y: 0 }` | Where on the parent a child's layout is anchored. |
| `@onLayoutAnimationStart` | `() => void` | | Layout animation started. |
| `@onLayoutAnimationComplete` | `() => void` | | Layout animation finished. |

See [Layout animations](/docs/layout-animations).

### Advanced

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@custom` | `unknown` | | Data for dynamic variants, as above. |
| `@inherit` | `boolean` | `true` | Whether to inherit variant labels from the parent. |
| `@transformTemplate` | `(transform, generated: string) => string` | | Build the element's `transform` yourself from its transform values. Return a string; `generated` is the transform Motion would have used. |
| `@style` | `MotionStyle` | | As above: static styles, transforms and motion values. |
| `@tag` | `string` | `"div"` | `<Motion>` only: the element to render. |

```gjs
const template = ({ x, rotate }) => `rotate(${rotate}) translateX(${x})`;

<template>
  <motion.div @transformTemplate={{template}} @animate={{hash x=100 rotate=45}} />
</template>
```

## Not yet supported

These parts of Motion for React's `motion` component have no ember-motion equivalent yet:

- `pinch` and `whilePinch` (pinch-to-zoom gestures).
- `motion.create()`. Use the [`{{motion}}` modifier](#animating-your-own-components) on components instead.

## Related

- [`{{motion}}` modifier](/docs/motion-modifier)
- [Animation](/docs/animation), [Gestures](/docs/gestures), [Layout animations](/docs/layout-animations)
- [TypeScript & Glint](/docs/typescript)

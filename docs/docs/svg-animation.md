---
title: SVG animation
description: Animate SVG elements, attributes, paths and viewBox with ember-motion, including line drawing with pathLength.
---

# SVG animation

Every SVG element has a motion component, from `<motion.svg>` to `<motion.circle>`, `<motion.path>`, `<motion.rect>` and `<motion.g>`. They animate attributes, CSS and transforms like any other motion element, and add a few SVG-only tricks, like line drawing.

<EmberDemo name="svg-animation/path-drawing" title="Line drawing" height="300px">

<<< @/demos/svg-animation/path-drawing.gts

</EmberDemo>

## Usage

Use SVG motion components inside an `<svg>` (or `<motion.svg>`), exactly where you'd use the plain elements:

```gjs
<svg viewBox="0 0 100 100">
  <motion.circle
    cx="50"
    cy="50"
    @initial={{hash r=0}}
    @animate={{hash r=40}}
  />
</svg>
```

Gestures, variants, exit animations and `@style` motion values all work on SVG elements. [Layout animations](/docs/layout-animations) don't; animate the attributes instead.

## Attributes

Attributes are animated by name. Motion knows which values on an SVG element are attributes (`cx`, `r`, `fill`, `stroke`, `d`, `points` …) and which are CSS, and renders each the right way.

<EmberDemo name="svg-animation/attributes" title="Animating cx, r and position" height="300px">

<<< @/demos/svg-animation/attributes.gts

</EmberDemo>

### Transforms

Transforms (`x`, `y`, `scale`, `rotate` …) are applied with CSS `transform`, just like HTML. Motion sets `transform-box: fill-box` so each element rotates and scales around its own centre by default, rather than the SVG's origin. Change the origin with `originX` and `originY`.

### attrX, attrY and attrScale

Because `x`, `y` and `scale` animate transforms, the `x`, `y` and `scale` **attributes** need different names: `attrX`, `attrY` and `attrScale`. The rectangle in the demo above moves with `attrX`.

```gjs
<motion.rect @animate={{hash attrX=100 attrY=50}} />
```

### Paths and points

`d` and `points` can be animated between shapes as long as they have the same structure: the same number and kinds of commands or points. For morphing between arbitrary shapes, interpolate the path with a library like Flubber and drive `d` with a [motion value](/docs/motion-value).

## Line drawing

`pathLength`, `pathOffset` and `pathSpacing` draw strokes on `path`, `circle`, `ellipse`, `line`, `polygon`, `polyline` and `rect`. All three are progress values between `0` and `1`, so you don't need to measure the element's length:

| Value | Description |
| ----- | ----------- |
| `pathLength` | How much of the stroke is drawn. `0` is none, `1` is all of it. |
| `pathOffset` | How far along the stroke the drawn part starts. |
| `pathSpacing` | The gap between repeated drawn segments (default `1`). |

```gjs
<motion.path
  d="M 10 50 L 90 50"
  stroke="currentColor"
  fill="none"
  @initial={{hash pathLength=0}}
  @animate={{hash pathLength=1}}
/>
```

Line drawing works by setting `stroke-dasharray` and `stroke-dashoffset`, so it replaces any dashes of your own.

A spinner is a short segment moving around the path:

```gjs
const forever = Infinity;

<template>
  <motion.circle
    cx="50" cy="50" r="40" fill="none" stroke="currentColor"
    @initial={{hash pathLength=0.25 pathOffset=0}}
    @animate={{hash pathOffset=1}}
    @transition={{hash duration=1 ease="linear" repeat=forever}}
  />
</template>
```

## viewBox

`<motion.svg>` can animate its `viewBox`, to pan and zoom the drawing inside:

<EmberDemo name="svg-animation/viewbox" title="Animating viewBox" height="300px">

<<< @/demos/svg-animation/viewbox.gts

</EmberDemo>

## Related

- [Animation](/docs/animation)
- [Variants](/docs/variants): the line drawing demo staggers with `@custom`.
- [Motion values](/docs/motion-value)

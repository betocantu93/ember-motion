---
title: Scroll animations
description: Scroll-triggered animations with whileInView and scroll-linked animations with useScroll, useTransform and useSpring in ember-motion.
---

# Scroll animations

There are two kinds of scroll animation:

- **Scroll-triggered:** an animation plays when an element enters or leaves the viewport.
- **Scroll-linked:** values are tied directly to scroll progress, like a reading progress bar or parallax.

ember-motion does both. The demos on this page scroll inside their own container, so they point Motion at it with a [ref](/docs/create-ref). For page scrolling, leave the container out.

## Scroll-triggered animations

Use `@whileInView` to animate an element while it's in view. Set `once` in `@viewport` to only animate it the first time:

<EmberDemo name="scroll-animations/reveal" title="Revealing cards" height="340px">

<<< @/demos/scroll-animations/reveal.gts

</EmberDemo>

```gjs
<motion.section
  @initial={{hash opacity=0 y=40}}
  @whileInView={{hash opacity=1 y=0}}
  @viewport={{hash once=true amount=0.5}}
/>
```

### Viewport options

| Option | Type | Default | Description |
| ------ | ---- | ------- | ----------- |
| `once` | `boolean` | `false` | Stop observing after the element first enters. |
| `root` | `ElementRef` | Window | A ref to the scrollable element to use as the viewport. |
| `margin` | `string` | `"0px"` | Grow or shrink the viewport, like CSS margin. `"0px 0px -200px 0px"` triggers 200px later. |
| `amount` | `"some" \| "all" \| number` | `"some"` | How much of the element must be visible. A number is a fraction from `0` to `1`. |

`@onViewportEnter` and `@onViewportLeave` are called as it enters and leaves. Variant labels work too, so a parent's `@whileInView="visible"` can stagger in its children.

### Tracking visibility in state

To use visibility in a template or getter, rather than to animate, use [`useInView`](/docs/use-in-view). It returns tracked state:

```gts
import Component from '@glimmer/component';
import { createRef, useInView } from 'ember-motion';

export default class Video extends Component {
  ref = createRef();
  inView = useInView(this, this.ref, { amount: 0.5 });

  <template>
    <div {{this.ref}}>{{if this.inView.isInView "Playing" "Paused"}}</div>
  </template>
}
```

## Scroll-linked animations

[`useScroll`](/docs/use-scroll) returns [motion values](/docs/motion-value) that track scroll. Pass the component as the owner, so it stops listening when the component is destroyed:

```js
scroll = useScroll(this);
// this.scroll.scrollY, scrollYProgress, scrollX, scrollXProgress
```

`scrollX` and `scrollY` are in pixels; `scrollXProgress` and `scrollYProgress` go from `0` to `1`. Pass any of them to `@style` and the element updates on every scroll, without re-rendering.

### Scroll progress

A reading progress bar is `scrollYProgress` bound to `scaleX`. Here it's smoothed with [`useSpring`](/docs/use-spring):

<EmberDemo name="scroll-animations/progress" title="Scroll progress bar" height="340px">

<<< @/demos/scroll-animations/progress.gts

</EmberDemo>

For the whole page, drop the container:

```gts
export default class ProgressBar extends Component {
  scroll = useScroll(this);
  scaleX = useSpring(this.scroll.scrollYProgress, { stiffness: 100, damping: 30 });

  <template>
    <motion.div class="progress-bar" @style={{hash scaleX=this.scaleX}} />
  </template>
}
```

### Transforming scroll

[`useTransform`](/docs/use-transform) maps scroll to any other value. Combine it with `target` to track an element's progress through the viewport, for parallax and similar effects:

<EmberDemo name="scroll-animations/parallax" title="Parallax with target and offset" height="340px">

<<< @/demos/scroll-animations/parallax.gts

</EmberDemo>

`useTransform` can output anything Motion can animate, including colours and strings:

```js
backgroundColor = useTransform(this.scroll.scrollYProgress, [0, 1], ['#ffb224', '#ff2e63']);
```

### useScroll options

| Option | Type | Default | Description |
| ------ | ---- | ------- | ----------- |
| `container` | `ElementRef` | Window | The scrollable element to track. |
| `target` | `ElementRef` | | Track this element's progress through the container instead of the container's own scroll. |
| `offset` | `string[]` | `["start start", "end end"]` | Where the target and container meet at the start and end of the progress. |
| `axis` | `"x" \| "y"` | `"y"` | The axis `offset` applies to. |

An offset is a pair: the first part refers to the **target**, the second to the **container**. `"start end"` means "the start of the target meets the end of the container", i.e. the target has just come into view. Each part can be `start`, `center` or `end`, a number from `0` to `1`, a percentage or a pixel value.

| Offset | Progress is `0` → `1` while… |
| ------ | ---------------------------- |
| `["start end", "end start"]` | the target crosses the whole viewport. |
| `["start start", "end end"]` | the target scrolls by while larger than the viewport. |
| `["start end", "end end"]` | the target scrolls into view. |
| `["start start", "end start"]` | the target scrolls out of view. |

### Reacting in JavaScript

To run code as scroll changes, subscribe with [`useMotionValueEvent`](/docs/use-motion-value-event), or derive tracked state with [`trackedValue`](/docs/tracked-value):

```js
scroll = useScroll(this);
progress = trackedValue(this, this.scroll.scrollYProgress);

get percent() {
  return Math.round(this.progress.current * 100);
}
```

## The vanilla scroll function

`useScroll` is built on Motion's [`scroll()`](/docs/scroll) function, which is also exported. It can drive any animation, including ones created with `animate()`, with scroll, and runs on the browser's native ScrollTimeline where it can.

## Related

- [`useScroll`](/docs/use-scroll)
- [`useInView`](/docs/use-in-view)
- [`useTransform`](/docs/use-transform)
- [Gestures: in view](/docs/gestures#in-view)

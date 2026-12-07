---
title: useScroll
description: Motion values for scroll position and scroll progress, of the page or any scrollable element, for scroll-linked animations, progress bars and parallax.
---

# useScroll

`useScroll` creates motion values that follow a scroll position: of the page, of a scrollable element, or of an element's journey through a scrollable area. Bind them to styles for scroll-linked effects like progress indicators and parallax, without re-rendering on scroll.

```js
import { useScroll } from 'ember-motion';

scroll = useScroll(this);
// this.scroll.scrollY, this.scroll.scrollYProgress, ...
```

<EmberDemo name="use-scroll/container-progress" title="Reading progress of a scrollable panel" height="340px">

<<< @/demos/use-scroll/container-progress.gts

</EmberDemo>

::: tip
For animations that should play once when an element *enters* the viewport, rather than follow the scroll position, use [`@whileInView`](/docs/scroll-animations) or [`useInView`](/docs/use-in-view).
:::

## Usage

`useScroll(owner, options)` returns an object of six motion values:

| Value             | Description                                                         |
| ----------------- | ------------------------------------------------------------------- |
| `scrollX`         | Horizontal scroll offset in pixels.                                 |
| `scrollY`         | Vertical scroll offset in pixels.                                   |
| `scrollXProgress` | Horizontal progress between the offsets, from `0` to `1`.           |
| `scrollYProgress` | Vertical progress between the offsets, from `0` to `1`.             |
| `scrollXLength`   | The scrollable distance on the x axis, in pixels.                   |
| `scrollYLength`   | The scrollable distance on the y axis, in pixels.                   |

The owner (usually `this`) controls the subscription: listening starts after the owner renders and stops when it's destroyed.

### Page scroll

With no options, `useScroll` tracks the page. Here the bar reflects how far you've scrolled through this documentation page:

<EmberDemo name="use-scroll/page-progress" title="Page scroll" height="240px">

<<< @/demos/use-scroll/page-progress.gts

</EmberDemo>

A classic reading-progress bar fixed to the top of the window is the same idea:

```gjs
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useScroll } from 'ember-motion';

export default class ReadingProgress extends Component {
  scroll = useScroll(this);

  <template>
    <motion.div
      class="reading-progress"
      @style={{hash scaleX=this.scroll.scrollYProgress originX=0}}
    />
  </template>
}
```

```css
.reading-progress {
  position: fixed;
  inset: 0 0 auto;
  height: 4px;
  background: orange;
}
```

### Element scroll

To track an element that scrolls, create a ref with [`createRef`](/docs/create-ref), attach it to the element as a modifier, and pass it as `container`:

```gjs
export default class Panel extends Component {
  container = createRef();
  scroll = useScroll(this, { container: this.container });

  <template>
    <div class="panel" style="overflow-y: auto" {{this.container}}>...</div>
  </template>
}
```

Until the ref's element is attached, the values stay at `0`. If the element is replaced (for example inside an `{{#if}}`), `useScroll` stops listening to the old element and starts on the new one.

### Element position

Pass a `target` ref to measure an element's progress through the container (or through the viewport, if there's no container), rather than the container's own scroll:

```js
target = createRef();
scroll = useScroll(this, {
  target: this.target,
  offset: ['start end', 'end start'],
});
```

<EmberDemo name="use-scroll/target" title="Tracking an element through a container" height="320px">

<<< @/demos/use-scroll/target.gts

</EmberDemo>

### Scroll offsets

`offset` describes where progress starts and ends, as a list of intersections between the **target** and the **container**. Each entry is `"<target> <container>"`: `"start end"` means "the start of the target meets the end of the container".

The default is `["start start", "end end"]`: progress is `0` when the top of the target reaches the top of the container, and `1` when the bottoms meet. Without a `target`, the target is the scrollable content itself, so that default spans the whole scroll range.

Each side of an intersection can be:

- A name: `"start"`, `"center"` or `"end"`.
- A number from `0` to `1`: `0` is the start, `1` the end. `"0 1"` is the same as `"start end"`.
- Pixels: `"100px"`, `"-50px"`.
- Percent of the element: `"50%"`.
- Viewport units: `"vh"`, `"vw"` (for example `"25vh"`).

Some common offsets:

| Offset                        | Progress runs                                               |
| ----------------------------- | ----------------------------------------------------------- |
| `["start end", "end start"]`  | From the target entering the container to leaving it.       |
| `["start end", "start start"]`| While the target enters, until it reaches the top.          |
| `["end end", "end start"]`    | While the target exits.                                     |
| `["center end", "center center"]` | From entering until the target is centred.              |

More than two offsets are allowed; progress is spread evenly across them.

### Animating with scroll values

Scroll values are plain motion values, so the usual tools apply. Map progress to any style with [`useTransform`](/docs/use-transform):

```js
scroll = useScroll(this);
backgroundColor = useTransform(this.scroll.scrollYProgress, [0, 1], ['#ffb224', '#ff2e63']);
```

Smooth the bar with [`useSpring`](/docs/use-spring):

```js
progress = useSpring(this.scroll.scrollYProgress, { stiffness: 120, damping: 30, restDelta: 0.001 });
```

React to it with [`useMotionValueEvent`](/docs/use-motion-value-event), or read it from a getter with [`trackedValue`](/docs/tracked-value).

## Options

| Name        | Type                  | Default                     | Description                                                           |
| ----------- | --------------------- | --------------------------- | --------------------------------------------------------------------- |
| `container` | `ElementRef`          | the page                    | The scrollable element to track.                                      |
| `target`    | `ElementRef`          | the container's content     | An element whose position through the container to track.            |
| `offset`    | `string[]`            | `["start start", "end end"]`| The intersections where progress is `0` and `1`. See above.           |
| `axis`      | `"x" \| "y"`          | `"y"`                       | Accepted for parity with `scroll()`. `useScroll` always reports both axes. |

`container` and `target` accept a ref from `createRef()` or any `{ current: element }` object.

## Related

- [Scroll animations](/docs/scroll-animations)
- [`scroll()`](/docs/scroll), the vanilla equivalent
- [`useInView`](/docs/use-in-view)
- [`useTransform`](/docs/use-transform)

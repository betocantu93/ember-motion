---
title: scroll
description: Motion's scroll() function, for linking animations and callbacks to the scroll position of the page or any element, used from Ember modifiers.
---

# scroll

`scroll()` links an animation, or a callback, to a scroll position. As the page or an element scrolls, the animation's progress follows it. It's the vanilla function behind [`useScroll`](/docs/use-scroll).

```js
import { animate, scroll } from 'ember-motion';

scroll(animate('.progress', { scaleX: [0, 1] }, { ease: 'linear' }));
```

Where the browser supports `ScrollTimeline`, animations of `opacity`, `transform`, `filter` and `clip-path` are handed to it, so they run off the main thread.

<EmberDemo name="scroll/progress" title="scroll() in a modifier" height="320px">

<<< @/demos/scroll/progress.gts

</EmberDemo>

## Using it in Ember

`scroll()` returns a function that stops it, so it fits a function-based modifier from [ember-modifier](https://github.com/ember-modifier/ember-modifier): set it up when the element is inserted and return the cleanup.

```js
import { modifier } from 'ember-modifier';
import { animate, scroll } from 'ember-motion';

// <header {{shrinkOnScroll}}>
export const shrinkOnScroll = modifier((header) =>
  scroll(animate(header, { height: ['96px', '56px'] }, { ease: 'linear' }), {
    offset: ['0px', '200px'],
  }),
);
```

In components, [`useScroll`](/docs/use-scroll) gives you the same information as motion values to bind with `@style`.

## Usage

### Scroll-linked animations

Pass the controls returned by [`animate()`](/docs/animate). Use `ease: "linear"`, so the animation's progress matches the scroll exactly. Sequences work too:

```js
scroll(
  animate([
    ['.hero h1', { opacity: [1, 0] }],
    ['.hero img', { scale: [1, 1.2] }, { at: '<' }],
  ]),
);
```

### Callbacks

Pass a function to receive progress, from `0` to `1`, and an `info` object with the details of both axes:

```js
scroll((progress, info) => {
  console.log(progress, info.y.current, info.y.velocity);
});
```

| `info.x` / `info.y` | Description                                       |
| ------------------- | ------------------------------------------------- |
| `current`           | Scroll offset in pixels.                          |
| `progress`          | Progress between the offsets, `0` to `1`.         |
| `scrollLength`      | Total scrollable distance in pixels.              |
| `velocity`          | Scroll velocity, in pixels per second.            |

### Scrollable elements

By default `scroll()` tracks the page. Pass `container` to track an element that scrolls:

```js
scroll(animation, { container: element });
```

### Horizontal scroll

`axis: "x"` makes progress follow horizontal scroll:

```js
scroll(animation, { container: carousel, axis: 'x' });
```

### Tracking an element

Pass `target` to track an element's progress through the container (or viewport), and `offset` to choose where progress starts and ends:

```js
// 0 when the section's top enters the bottom of the viewport,
// 1 when its bottom leaves the top.
scroll(animate(section, { opacity: [0, 1, 1, 0] }), {
  target: section,
  offset: ['start end', 'end start'],
});
```

Offsets are explained in detail on the [`useScroll`](/docs/use-scroll#scroll-offsets) page.

## Options

| Name        | Type              | Default                       | Description                                              |
| ----------- | ----------------- | ----------------------------- | -------------------------------------------------------- |
| `container` | `Element`         | the page                      | The scrollable element.                                  |
| `target`    | `Element`         | the container's content       | Track this element's position within the container.     |
| `axis`      | `"x" \| "y"`      | `"y"`                         | The axis that drives `progress`.                         |
| `offset`    | `string[]`        | `["start start", "end end"]`  | Where progress is `0` and `1`.                           |

**Returns** a function that stops tracking.

## Related

- [`useScroll`](/docs/use-scroll)
- [Scroll animations](/docs/scroll-animations)
- [`inView()`](/docs/in-view)
- [`animate()`](/docs/animate)

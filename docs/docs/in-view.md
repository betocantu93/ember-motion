---
title: inView
description: Motion's inView() function, for running code when elements enter and leave the viewport or a scrolling element, from Ember modifiers.
---

# inView

`inView()` calls a function when an element scrolls into view, and optionally another when it leaves. It's a small, ergonomic wrapper around `IntersectionObserver` that shares observers between elements.

```js
import { animate, inView } from 'ember-motion';

inView('.feature', (element) => {
  animate(element, { opacity: 1, y: 0 });
});
```

<EmberDemo name="in-view/reveal" title="inView() in a modifier" height="300px">

<<< @/demos/in-view/reveal.gts

</EmberDemo>

## Using it in Ember

`inView()` returns a function that stops observing. Return it from a function-based modifier ([ember-modifier](https://github.com/ember-modifier/ember-modifier)) and the observer is removed with the element:

```js
import { modifier } from 'ember-modifier';
import { animate, inView } from 'ember-motion';

// <section {{revealOnScroll}}>
export const revealOnScroll = modifier((element) =>
  inView(element, () => {
    animate(element, { opacity: [0, 1], y: [40, 0] }, { duration: 0.6 });
  }),
);
```

In components, there are higher-level options: [`@whileInView`](/docs/scroll-animations) animates a motion element while it's visible, and [`useInView`](/docs/use-in-view) gives you a tracked flag.

## Usage

### Elements

The first argument is an element, a list of elements or a selector. Each element is tracked separately, and the callback receives the element that entered, plus the `IntersectionObserverEntry`:

```js
inView('img[data-src]', (img, entry) => {
  img.src = img.dataset.src;
});
```

### Leaving the viewport

Return a function from the callback and it's called when the element leaves. The next time the element enters, the first callback runs again:

```js
inView(video, (element) => {
  element.play();
  return () => element.pause();
});
```

### Once

If the callback doesn't return a function, it still runs each time the element re-enters. To act only the first time, stop observing from inside the callback:

```js
const stop = inView(element, () => {
  animate(element, { opacity: 1 });
  stop();
});
```

### Options

`root` tests against a scrolling element instead of the viewport. `margin` grows or shrinks the area (CSS margin syntax, `px` or `%`). `amount` is how much of the element must be visible: `"some"`, `"all"` or a number from `0` to `1`.

```js
inView(element, onEnter, { root: scroller, margin: '0px 0px -100px 0px', amount: 0.5 });
```

| Name     | Type                         | Default  | Description                                |
| -------- | ---------------------------- | -------- | ------------------------------------------ |
| `root`   | `Element`                    | viewport | The element to test intersection against.  |
| `margin` | `string`                     | `"0px"`  | Margin around the root.                    |
| `amount` | `"some" \| "all" \| number`  | `"some"` | How much of the element must be visible.   |

**Returns** a function that stops observing every element.

## Related

- [`useInView`](/docs/use-in-view)
- [Scroll animations](/docs/scroll-animations)
- [`scroll()`](/docs/scroll)

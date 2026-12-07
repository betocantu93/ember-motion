---
title: useInView
description: Tracked state that says whether an element is inside the viewport or a scrolling container, for lazy loading, reveal effects and scroll-driven UI.
---

# useInView

`useInView` watches an element and keeps a tracked `isInView` flag up to date as it enters and leaves the viewport. Templates and getters that read it update automatically.

```js
import { createRef, useInView } from 'ember-motion';

ref = createRef();
inView = useInView(this, this.ref);
// this.inView.isInView
```

<EmberDemo name="use-in-view/indicator" title="Watching an element" height="320px">

<<< @/demos/use-in-view/indicator.gts

</EmberDemo>

::: tip
To *animate* an element as it scrolls into view, you usually don't need this hook: give the element [`@whileInView`](/docs/scroll-animations) instead. `useInView` is for everything else, such as loading data, starting a video, or changing other elements.
:::

## Usage

Create a ref with [`createRef`](/docs/create-ref), attach it to the element, and pass the owner and the ref to `useInView`:

```gjs
import Component from '@glimmer/component';
import { createRef, useInView } from 'ember-motion';

export default class LazyImage extends Component {
  ref = createRef();
  inView = useInView(this, this.ref, { once: true, margin: '200px' });

  <template>
    <div class="frame" {{this.ref}}>
      {{#if this.inView.isInView}}
        <img src={{@src}} alt={{@alt}} />
      {{/if}}
    </div>
  </template>
}
```

`useInView` returns an `InViewState`. Its `isInView` property is tracked; `current` is an alias for code ported from React, where the hook returns the boolean directly.

Observation starts once the ref has an element and stops when the owner is destroyed. If the ref moves to another element, the new one is observed instead.

### Only once

With `once: true`, `isInView` becomes `true` the first time the element enters, then stays `true` and stops observing. Ideal for lazy loading and one-off reveals.

### How much is "in view"

`amount` sets how much of the element must be visible:

- `"some"` (default): any part of it.
- `"all"`: all of it.
- A number between `0` and `1`: that fraction of it, e.g. `0.5` for half.

### Margins

`margin` grows or shrinks the area the element is tested against, using CSS margin syntax. Positive values detect the element before it arrives; negative values wait until it's further in:

```js
// Start loading 200px before it scrolls into view.
inView = useInView(this, this.ref, { margin: '200px 0px' });

// Only count it once it's 100px inside the viewport.
inView = useInView(this, this.ref, { margin: '-100px' });
```

::: warning
Margins on the viewport don't apply inside iframes, a limitation of `IntersectionObserver`. Pass a `root` to measure against an element instead.
:::

### Inside a scrolling element

By default the element is tested against the browser viewport. If it scrolls inside another element, pass that element as `root`, as in the example above:

```js
root = createRef();
item = createRef();
inView = useInView(this, this.item, { root: this.root });
```

### Starting state

`isInView` starts as `false`. For content you know is already on screen when it renders, such as the top of a page rendered on the server, set `initial: true` to avoid a flash of the "out of view" state.

## Options

| Name      | Type                           | Default  | Description                                                                 |
| --------- | ------------------------------ | -------- | --------------------------------------------------------------------------- |
| `root`    | `ElementRef`                   | viewport | The scrolling element to test against.                                      |
| `margin`  | `string`                       | `"0px"`  | Margin around the root, in CSS margin syntax, in `px` or `%`.               |
| `amount`  | `"some" \| "all" \| number`    | `"some"` | How much of the element must be visible.                                    |
| `once`    | `boolean`                      | `false`  | Stop observing after the element first enters.                              |
| `initial` | `boolean`                      | `false`  | The value of `isInView` before the first observation.                       |

## Related

- [Scroll animations](/docs/scroll-animations)
- [`inView()`](/docs/in-view), the vanilla equivalent
- [`useScroll`](/docs/use-scroll)
- [`createRef`](/docs/create-ref)

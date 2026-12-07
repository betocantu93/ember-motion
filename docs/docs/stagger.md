---
title: stagger
description: Motion's stagger() function, for offsetting the delay of each element in a group animation, from the first, last, centre, edges, a random order or across a grid.
---

# stagger

When `animate()` targets several elements, `stagger()` spreads their start times out, so they move one after another instead of all at once.

```js
import { animate, stagger } from 'ember-motion';

animate('li', { opacity: 1, y: 0 }, { delay: stagger(0.1) });
```

<EmberDemo name="stagger/list" title="Stagger origins" height="260px">

<<< @/demos/stagger/list.gts

</EmberDemo>

## Usage

Pass `stagger(duration)` as the `delay` of an animation, where `duration` is the time in seconds between each element:

```js
animate(listElement.children, { x: [-20, 0], opacity: [0, 1] }, { delay: stagger(0.05) });
```

It works the same with a scoped `animate` from [`useAnimate`](/docs/use-animate), and inside [sequences](/docs/animate#sequences):

```js
this.animate([
  ['.title', { opacity: 1 }],
  ['.item', { opacity: 1, y: 0 }, { delay: stagger(0.08) }],
]);
```

::: tip Motion components
For `motion` components, staggering is declared on the parent's [variants](/docs/variants) with `delayChildren: stagger(0.1)` or `staggerChildren: 0.1` in its transition. See [Variants: orchestration](/docs/variants).
:::

### Start delay

`startDelay` delays the whole group before the first element starts:

```js
animate('.dot', { scale: 1 }, { delay: stagger(0.1, { startDelay: 0.5 }) });
```

### Origin

`from` chooses which element starts first:

| `from`      | Order                                                             |
| ----------- | ----------------------------------------------------------------- |
| `"first"`   | First to last (default).                                          |
| `"last"`    | Last to first.                                                    |
| `"center"`  | From the middle outwards.                                         |
| `"edges"`   | From both ends inwards.                                           |
| `"random"`  | In a random order.                                                |
| `number`    | Outwards from the element at that index.                          |

```js
animate('.key', { y: [0, -10, 0] }, { delay: stagger(0.04, { from: 'center' }) });
```

### Easing

`ease` distributes the delays along an easing curve rather than evenly. The total time stays the same, but the gaps bunch up at one end:

```js
animate('li', { opacity: 1 }, { delay: stagger(0.1, { ease: 'easeOut' }) });
```

It accepts any [easing](/docs/easing-functions): a name, a cubic bezier array or a function.

### Grids

For elements laid out in a grid, pass `grid: [columns, rows]`. Delays are then based on each element's 2D distance from the origin, so a stagger from the centre ripples out in a circle:

```js
animate('.cell', { scale: [0.5, 1] }, { delay: stagger(0.03, { grid: [8, 6], from: 'center' }) });
```

## Options

| Name         | Type                                                                | Default   | Description                                               |
| ------------ | ------------------------------------------------------------------- | --------- | --------------------------------------------------------- |
| `startDelay` | `number`                                                            | `0`       | Seconds to wait before the first element starts.          |
| `from`       | `"first" \| "last" \| "center" \| "edges" \| "random" \| number`    | `"first"` | Where the stagger starts.                                 |
| `ease`       | `Easing`                                                            | linear    | How delays are distributed.                               |
| `grid`       | `[number, number]`                                                  | -         | Columns and rows, to stagger by 2D distance.              |

## Related

- [`animate()`](/docs/animate)
- [`useAnimate`](/docs/use-animate)
- [Variants](/docs/variants)

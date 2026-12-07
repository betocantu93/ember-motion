---
title: useCycle
description: Cycle through a list of values, such as variant labels or targets, with tracked state that re-renders whatever reads it.
---

# useCycle

`useCycle` holds a list of values and an index into it. Call `cycle()` to move to the next value (wrapping back to the first), and read the current one from `current`. Its state is tracked, so templates update when it cycles.

```js
import { useCycle } from 'ember-motion';

x = useCycle(0, 50, 100);
// this.x.current, this.x.cycle()
```

It's a small convenience for toggles and multi-state animations, and pairs nicely with [variants](/docs/variants).

<EmberDemo name="use-cycle/cycle" title="Cycling targets" height="280px">

<<< @/demos/use-cycle/cycle.gts

</EmberDemo>

## Usage

Pass the values as arguments. The first one is current to begin with:

```gjs
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { motion, useCycle } from 'ember-motion';

export default class Menu extends Component {
  state = useCycle('closed', 'open');

  <template>
    <button type="button" {{on "click" this.state.cycle}}>Menu</button>
    <motion.nav @animate={{this.state.current}} @variants={{this.variants}} />
  </template>

  variants = {
    open: { opacity: 1, height: 'auto' },
    closed: { opacity: 0, height: 0 },
  };
}
```

`cycle` is a bound function, so it can be passed straight to `on`. The click event `on` passes it is ignored, since it isn't a number.

### Jumping to an item

Pass an index to `cycle()` to jump to a specific item:

```js
this.state.cycle(0); // back to the first value
```

In a template, use `fn` to pass the index: `{{on "click" (fn this.state.cycle 0)}}`.

### Values of any type

Items can be numbers, strings, targets or anything else:

```js
size = useCycle({ scale: 1 }, { scale: 1.5 }, { scale: 0.5 });
```

```hbs
<motion.div @animate={{this.size.current}} />
```

## API

`useCycle(...items)` returns an object with:

| Member            | Type                       | Description                                                         |
| ----------------- | -------------------------- | ------------------------------------------------------------------- |
| `current`         | `T`                        | The current item. Tracked.                                          |
| `index`           | `number`                   | The current index. Tracked.                                         |
| `items`           | `T[]`                      | The items passed in.                                                |
| `cycle(index?)`   | `(index?: number) => void` | Move to the next item, or to `index`.                               |

::: info Differences from React
React's `useCycle` returns a `[current, cycle]` tuple. In Ember, state lives on an object so it can be tracked: read `current` from it rather than destructuring.
:::

## Related

- [Variants](/docs/variants)
- [Animation](/docs/animation)

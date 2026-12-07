---
title: useMotionTemplate
description: Combine motion values into a string motion value with a tagged template literal, for filters, shadows, gradients and other compound styles.
---

# useMotionTemplate

`useMotionTemplate` builds a string motion value from a template literal. Any motion values you interpolate are read on every change, so the string stays current without re-rendering anything.

```js
import { useMotionTemplate } from 'ember-motion';

blur = useMotionValue(4, this);
filter = useMotionTemplate`blur(${this.blur}px)`;
```

It's the tool for styles that take several numbers at once, such as `filter`, `box-shadow`, `background-image` gradients, `clip-path` or `mask-image`.

<EmberDemo name="use-motion-template/shadow" title="A shadow that follows the drag" height="320px">

<<< @/demos/use-motion-template/shadow.gts

</EmberDemo>

## Usage

Call `useMotionTemplate` as a tag on a template literal, usually in a class field. Both motion values and plain values can be interpolated:

```gjs
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useMotionValue, useMotionTemplate } from 'ember-motion';

export default class Spotlight extends Component {
  x = useMotionValue(50, this);
  y = useMotionValue(50, this);
  size = 120;
  background = useMotionTemplate`radial-gradient(${this.size}px circle at ${this.x}% ${this.y}%, #ffb224, transparent)`;

  <template>
    <motion.div class="card" @style={{hash backgroundImage=this.background}} />
  </template>
}
```

Plain values are captured once, when the template is created. To change them later, make them motion values.

The result is an ordinary motion value: pass it to `@style`, transform it further with [`useTransform`](/docs/use-transform), or subscribe to it with [`useMotionValueEvent`](/docs/use-motion-value-event).

::: tip
Class fields are initialised in order, so define the motion values before the template that uses them.
:::

### Combining with transforms

`useMotionTemplate` is often the last step of a chain. Map raw input to the numbers you need with `useTransform`, then assemble the string:

```js
x = useMotionValue(0, this);
shadowX = useTransform(this.x, [-100, 100], [12, -12]);
boxShadow = useMotionTemplate`${this.shadowX}px 8px 24px rgba(0, 0, 0, 0.25)`;
```

## Arguments

| Name        | Type                                      | Description                                                |
| ----------- | ----------------------------------------- | ---------------------------------------------------------- |
| `fragments` | `TemplateStringsArray`                    | The literal parts of the template (supplied by the tag).    |
| `...values` | `MotionValue \| number \| string`         | The interpolated values. Motion values are read on change. |

**Returns** a `MotionValue<string>`.

## Related

- [Motion values](/docs/motion-value)
- [`useTransform`](/docs/use-transform)
- [`<MotionText>`](/docs/motion-text)

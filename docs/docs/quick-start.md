# Quick start

A five-minute tour: render your first animated element, add a gesture, and animate something out of the DOM.

## Example

<DemoFrame title="Example">
  <div class="stage-row">
    <div class="box"></div>
  </div>

  <template #code>

```gjs
import { Motion } from 'ember-motion';

<template>
  <Motion
    class="box"
    @initial={{hash opacity=0 scale=0.6}}
    @animate={{hash opacity=1 scale=1 rotate=180}}
    @transition={{hash type="spring" stiffness=300 damping=12}}
  />
</template>
```

  </template>
</DemoFrame>

::: tip
Placeholder page. The real content for this section is on its way; the example above only exists to exercise the demo frame and code styling.
:::

## Props

| Prop          | Type                  | Default | Description                                         |
| ------------- | --------------------- | ------- | --------------------------------------------------- |
| `@initial`    | `Target \| false`     | `-`     | Values the element starts from before it animates.  |
| `@animate`    | `Target`              | `-`     | Values to animate to whenever they change.          |
| `@transition` | `Transition`          | spring  | How to get there: spring, tween or inertia options. |
| `@as`         | `string`              | `"div"` | The element to render.                              |

## Demo primitives

Classes available to example content inside a `DemoFrame`.

<DemoFrame title="Primitives" height="360px" :replayable="false">
  <div class="stage-col">
    <div class="stage-row">
      <div class="box sm"></div>
      <div class="box"></div>
      <div class="box alt sm"></div>
      <div class="ball"></div>
      <div class="ball hot sm"></div>
      <div class="box ghost sm"></div>
    </div>
    <div class="stage-row">
      <span class="pill active">Active</span>
      <span class="pill">Pill</span>
      <button class="btn primary">Animate</button>
      <button class="btn">Reset</button>
    </div>
  </div>
</DemoFrame>

<DemoFrame title="Lists, cards and drag areas" height="320px">
  <div class="stage-row">
    <ul class="list">
      <li class="list-item">Tomato</li>
      <li class="list-item">Cucumber</li>
      <li class="list-item">Cheese</li>
    </ul>
    <div class="drag-area"><div class="box sm"></div></div>
    <div class="card"><h4>Card</h4><p>A raised surface for richer demo content.</p></div>
  </div>
</DemoFrame>

## Code

```gts
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Toggle extends Component<{ Args: { label: string } }> {
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn); // [!code highlight]

  <template>
    <button class="btn" type="button" {{on "click" this.toggle}}>
      {{@label}}
    </button>
    <div class="box" {{motion animate=(hash x=(if this.isOn 120 0))}}></div>
  </template>
}
```

```hbs
<Motion @animate={{hash opacity=1}} @whileHover={{hash scale=1.1}} as |m|>
  {{m.progress}}
</Motion>
```

::: info
Informational callout. Use `inline code` freely.
:::

::: warning
Layout animations need the element to be measurable, so avoid `display: contents`.
:::

::: danger
Removing a component without `AnimatePresence` skips its exit animation.
:::

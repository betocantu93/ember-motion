# Motion component

`<Motion>` renders a DOM element with animation superpowers. It accepts everything a normal element does, plus the animation props below.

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

---
title: useDragControls
description: Start a drag gesture on a motion element from a pointer event on a different element, for drag handles, scrubbers and sheets.
---

# useDragControls

Normally a draggable element starts dragging when it's pressed. `useDragControls` lets you start that drag from somewhere else: a handle, a track, or any element that receives a `pointerdown`.

```js
import { useDragControls } from 'ember-motion';

dragControls = useDragControls();
```

```hbs
<div {{on "pointerdown" this.startDrag}} />
<motion.div @drag="x" @dragControls={{this.dragControls}} />
```

<EmberDemo name="use-drag-controls/handle" title="Drag by a handle" height="300px">

<<< @/demos/use-drag-controls/handle.gts

</EmberDemo>

## Usage

Create the controls, pass them to the draggable element with `@dragControls`, and call `start()` with the pointer event from another element:

```gjs
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { motion, useDragControls } from 'ember-motion';

export default class Sheet extends Component {
  dragControls = useDragControls();

  startDrag = (event) => this.dragControls.start(event);

  <template>
    <div class="grabber" {{on "pointerdown" this.startDrag}}></div>
    <motion.div class="sheet" @drag="y" @dragControls={{this.dragControls}} />
  </template>
}
```

The draggable element keeps all of its other drag behaviour: `@dragConstraints`, `@dragElastic`, momentum, `@whileDrag` and the drag callbacks all apply.

::: tip
Add `touch-action: none` to the element that starts the drag, so touch devices don't scroll the page instead.
:::

### Only dragging from the handle

With `@dragControls` alone, the element can still be dragged directly too. Set `@dragListener={{false}}` so that only `start()` can begin a drag, as in the example above where pressing the card body does nothing.

### Snapping to the cursor

By default the element moves relative to where the pointer started. Pass `snapToCursor: true` and the element first jumps so it's centred under the pointer. That's how a scrubber or slider track works: press anywhere and the thumb follows.

<EmberDemo name="use-drag-controls/scrubber" title="Press anywhere on the track" height="200px">

<<< @/demos/use-drag-controls/scrubber.gts

</EmberDemo>

### One set of controls, many elements

Every element given the same controls starts dragging together when `start()` is called. `cancel()` and `stop()` also apply to all of them.

### `DragControls`

`useDragControls()` returns `new DragControls()`. It needs no owner, as it holds no subscriptions of its own: elements subscribe to it while they're rendered. You can also construct `DragControls` directly, for instance in a service.

## API

### `start(event, options?)`

Start dragging every subscribed element from a `pointerdown` event.

| Option              | Type      | Default | Description                                                                         |
| ------------------- | --------- | ------- | ----------------------------------------------------------------------------------- |
| `snapToCursor`      | `boolean` | `false` | Move the element under the pointer as the drag starts.                              |
| `distanceThreshold` | `number`  | `3`     | How far, in pixels, the pointer moves before dragging starts and a direction locks. |
| `immediate`         | `boolean` | `false` | Start straight away, without waiting for `distanceThreshold`.                       |

### `stop()`

End the current drag, as if the pointer were released. Momentum still applies.

### `cancel()`

End the current drag without momentum.

## Related

- [Gestures: drag](/docs/gestures)
- [`createRef`](/docs/create-ref), for `@dragConstraints`
- [`useVelocity`](/docs/use-velocity)

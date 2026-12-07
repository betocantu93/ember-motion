---
title: Reorder
description: Drag-to-reorder lists and tabs with Reorder.Group and Reorder.Item, including keyboard reordering.
---

# Reorder

`<Reorder.Group>` and `<Reorder.Item>` turn a list into one you can rearrange by dragging. As an item is dragged past its neighbours, the group calls `@onReorder` with the new order; you store it, Glimmer re-renders, and every item glides to its new place with a layout animation.

<EmberDemo name="reorder/list" title="Drag to reorder" height="340px">

<<< @/demos/reorder/list.gts

</EmberDemo>

## Usage

```gjs
import { Reorder } from 'ember-motion';

<template>
  <Reorder.Group @axis="y" @values={{this.items}} @onReorder={{this.setItems}}>
    {{#each this.items key="@identity" as |item|}}
      <Reorder.Item @value={{item}}>{{item}}</Reorder.Item>
    {{/each}}
  </Reorder.Group>
</template>
```

- `@values` is the array in its current order, and each `<Reorder.Item>`'s `@value` is one of its entries. Values are compared by identity, so objects work as well as strings.
- `@onReorder(newOrder, moved)` fires at every step of a drag, not only when it ends. Store `newOrder` (for example in a `@tracked` property) and render the list from it.
- Key the `{{#each}}` by identity or by a stable id, so Glimmer moves items instead of re-creating them.

`<Reorder.Group>` renders a `<ul>` and each item an `<li>` by default; choose other elements with `@as`.

### Horizontal lists

Set `@axis="x"` for a row. Both components accept every motion argument, so `@whileDrag` can lift the item being dragged:

<EmberDemo name="reorder/tabs" title='@axis="x" with @whileDrag' height="220px">

<<< @/demos/reorder/tabs.gts

</EmberDemo>

Without `@axis`, the group detects it from where the items are laid out. Use `@axis="xy"` for items that wrap onto several rows, like a grid.

### Drag handles

By default an item can be dragged from anywhere. To drag only from a handle, turn off the item's own listener with `@dragListener={{false}}` and start the drag from the handle with [drag controls](/docs/use-drag-controls):

<EmberDemo name="reorder/handle" title="Drag handle" height="320px">

<<< @/demos/reorder/handle.gts

</EmberDemo>

A click that ends a reordering drag isn't passed on to the item, so items can still have click handlers.

### Keyboard

Items are reachable with the keyboard as a single tab stop, like a toolbar:

| Key | Not grabbed | Grabbed |
| --- | --- | --- |
| Space | Grab the focused item | Drop it |
| Arrow keys (along the axis) | Move focus | Move the item one place |
| Home / End | Focus the first / last item | Move the item to the start / end |
| Escape |  | Put everything back as it was when grabbed |

Focus stays on the item as it moves. Keys pressed with Alt, Ctrl or Meta, or on elements inside the item, are left alone.

### Scrolling

While an item is dragged near the edge of a scrollable group (or of the scrollable element around it), the list scrolls so the item can travel further.

### Removing and adding items

Wrap the `{{#each}}` in [`<AnimatePresence>`](/docs/animate-presence) and give items an `@exit` to animate removals; new items animate in with `@initial` and `@animate` as usual.

## Arguments

### `<Reorder.Group>`

| Arg | Type | Default | Description |
| --- | --- | --- | --- |
| `@values` | `any[]` | | The values, in their current order. |
| `@onReorder` | `(newOrder, moved) => void` | | Called with the new order, and the value that moved, at each step. |
| `@axis` | `"x" \| "y" \| "xy"` | detected | The direction items are reordered in. |
| `@as` | `string` | `"ul"` | The element to render. |

Plus every [motion argument](/docs/motion-component#props).

### `<Reorder.Item>`

| Arg | Type | Default | Description |
| --- | --- | --- | --- |
| `@value` | `any` | | The entry of the group's `@values` this item renders. |
| `@as` | `string` | `"li"` | The element to render. |
| `@layout` | `true \| "position"` | `true` | The layout animation used as items move. |
| `@tabIndex` | `number` | managed | Override the single tab stop the group manages. |

Plus every motion argument, such as `@drag`-related ones (`@dragListener`, `@dragControls`, `@dragElastic`) and `@whileDrag`.

The `checkReorder(order, value, offset, velocity)` helper the group uses is also exported, for building your own reorderable layouts.

## Differences from React

- `<Reorder.Group>` yields nothing; render its items as you would any list.
- Items find their group through the DOM, so render them inside it, not elsewhere with `{{#in-element}}`.

## Related

- [Layout animations](/docs/layout-animations)
- [Gestures: drag](/docs/gestures)
- [useDragControls](/docs/use-drag-controls)
- [AnimatePresence](/docs/animate-presence)

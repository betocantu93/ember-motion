---
title: Layout animations
description: Animate size and position changes caused by re-rendering with @layout, create shared element transitions with @layoutId, and group layout animations with LayoutGroup.
---

# Layout animations

Some changes can't be animated with CSS: switching `justify-content`, reordering a grid, an element growing because its content changed. ember-motion can animate all of them. Add `@layout` and, whenever a render changes the element's size or position, Motion animates it from the old layout to the new one.

<EmberDemo name="layout-animations/toggle" title="Animating justify-content" height="220px">

<<< @/demos/layout-animations/toggle.gts

</EmberDemo>

Layout animations are performed with transforms, so they're smooth and cheap no matter which property caused the change.

## Usage

Any layout change made by re-rendering can be animated: changing a tracked property that affects a class, a style, the content or the order of elements.

```gjs
<motion.div
  class={{if this.isOpen "panel open" "panel"}}
  @layout={{true}}
/>
```

The animation uses the element's `@transition`, or a `layout` transition just for layout changes:

```gjs
<motion.div
  @layout={{true}}
  @animate={{hash opacity=0.5}}
  @transition={{hash opacity=(hash duration=0.2) layout=(hash type="spring" bounce=0.3)}}
/>
```

### Size changes

Size changes are animated by scaling the element. Text and children are corrected for that scale (see [scale correction](#scale-correction)), so a card can expand smoothly even as its content changes:

<EmberDemo name="layout-animations/expand" title="Expanding a card" height="320px">

<<< @/demos/layout-animations/expand.gts

</EmberDemo>

### Position or size only

`@layout` can animate only part of a change:

| Value | Animates |
| ----- | -------- |
| `true` | Position and size. |
| `"position"` | Only position. The size changes instantly. |
| `"size"` | Only size. The position changes instantly. |
| `"preserve-aspect"` | Position and size if the aspect ratio stays the same, otherwise only position. |
| `"x"` / `"y"` | Only along one axis. |

`"position"` is useful for children of an element whose size animates, like the heading in the card above, and for text whose wrapping would look odd if scaled.

### Reordering

Elements in an `{{#each}}` animate to their new positions when the list is re-ordered:

<EmberDemo name="layout-animations/shuffle" title="Shuffling" height="340px">

<<< @/demos/layout-animations/shuffle.gts

</EmberDemo>

For drag-to-reorder lists, see [Reorder](/docs/reorder).

## Shared layout animations

Give elements the same `@layoutId` and, when a new one renders as the old one is removed, the new one animates from the old one's size and position. It reads as one element moving across the page:

<EmberDemo name="layout-animations/shared-tabs" title="Shared underline" height="200px">

<<< @/demos/layout-animations/shared-tabs.gts

</EmberDemo>

```gjs
{{#each this.tabs as |tab|}}
  <button type="button" {{on "click" (fn this.select tab)}}>
    {{tab.label}}
    {{#if (eq tab this.selected)}}
      <motion.div class="underline" @layoutId="underline" />
    {{/if}}
  </button>
{{/each}}
```

If the old element is still on the page when the new one appears, they crossfade. Set `@layoutCrossfade={{false}}` to keep the new element's own opacity throughout.

### With exit animations

Wrap elements in [`<AnimatePresence>`](/docs/animate-presence) to animate back to the original element when the new one is removed. That's how you build an expanding card that collapses back into its thumbnail:

```gjs
<motion.div @layoutId="card" {{on "click" this.open}} />

<AnimatePresence>
  {{#if this.isOpen}}
    <motion.div @layoutId="card" class="modal" {{on "click" this.close}} />
  {{/if}}
</AnimatePresence>
```

### Namespacing

`@layoutId` is global: every element with the same id animates between each other, anywhere on the page. If a component that uses a `@layoutId` renders more than once, wrap each instance in a [`<LayoutGroup @id>`](/docs/layout-group) to keep them apart.

## Scale correction

Because layout animations scale elements, anything that scales with them would distort. Motion corrects:

- **Children** that have `@layout` too. Give text and other children `@layout` (often `"position"`) and they keep their size while the parent changes.
- **`borderRadius`** and **`boxShadow`** on the animating element itself, as long as Motion knows their values. Set them with `@style` (or animate them) rather than only in CSS:

```gjs
<motion.div @layout={{true}} @style={{hash borderRadius=20 boxShadow="0 4px 12px rgba(0,0,0,0.2)"}} />
```

Border radius set as a percentage is corrected too, and is a good way to keep a circle round as it changes size.

## Grouping

ember-motion measures every layout element before and after each render, so elements that move because a sibling changed animate too. Once you limit measuring with [`@layoutDependency`](#controlling-measurements), an element is only measured when its own dependency changes. [`<LayoutGroup>`](/docs/layout-group) links elements back together: when any layout element in a group updates, all of them measure and animate.

```gjs
<LayoutGroup>
  <Accordion @item={{1}} />
  <Accordion @item={{2}} />
</LayoutGroup>
```

## Controlling measurements

By default, every layout element is measured before and after every render that Ember performs, in case its layout changed. That's usually cheap, but with many elements you can tell Motion when to measure with `@layoutDependency`: the element is then only measured when this value changes (or when another member of its [group](#grouping) updates).

```gjs
<motion.nav @layout={{true}} @layoutDependency={{this.isOpen}} />
```

## Scrollable containers

Layout measurements are relative to the page. If a layout element is inside a scrollable element other than the window, add `@layoutScroll` to that container so Motion accounts for its scroll offset:

```gjs
<motion.div @layoutScroll={{true}} style="overflow: scroll">
  <motion.div @layout={{true}} />
</motion.div>
```

### Fixed and sticky containers

For layout elements inside a `position: fixed` or `sticky` container, add `@layoutRoot` to the container. Its children's layout is then measured relative to it, so the page scrolling doesn't throw them off:

```gjs
<motion.header @layoutRoot={{true}} style="position: fixed">
  <motion.div @layout={{true}} />
</motion.header>
```

::: warning
`@layoutScroll` and `@layoutRoot` currently only take effect on an element that also takes part in layout itself (it has `@layout`, `@layoutId` or `@drag`). See the note in [Troubleshooting](#troubleshooting).
:::

## Callbacks

| Arg | Description |
| --- | ----------- |
| `@onLayoutAnimationStart` | Called when a layout animation starts. |
| `@onLayoutAnimationComplete` | Called when a layout animation completes. |

## Options

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@layout` | `boolean \| "position" \| "size" \| "preserve-aspect" \| "x" \| "y"` | `false` | Animate layout changes. |
| `@layoutId` | `string` | | Animate between elements that share this id. |
| `@layoutDependency` | `unknown` | | Only measure layout when this value changes. |
| `@layoutCrossfade` | `boolean` | `true` | Crossfade shared elements with `@layoutId`. |
| `@layoutScroll` | `boolean` | `false` | This element scrolls: account for its scroll offset. |
| `@layoutRoot` | `boolean` | `false` | Measure children relative to this (fixed or sticky) element. |
| `@layoutAnchor` | `{ x, y } \| false` | `{ x: 0, y: 0 }` | Where on the parent a child's layout is anchored, e.g. `{ x: 0.5, y: 0.5 }` for centred flex layouts. |

## Troubleshooting

**Nothing animates.** Layout changes are detected around Ember renders. Changes made outside a render (a class toggled with `classList`, a resize from CSS media queries) aren't detected. Make sure the change comes from tracked state, and that the element isn't `display: inline`; transforms don't apply to inline elements.

**A sibling jumps instead of animating.** Only elements with `@layout` (or `@layoutId`) are animated, so give the sibling `@layout` too. If it has a `@layoutDependency` that didn't change, it wasn't measured: wrap the elements in a [`<LayoutGroup>`](#grouping).

**Children look stretched.** Give them `@layout` (or `@layout="position"`) so they're scale-corrected.

**Border radius or shadow distorts.** Set them with `@style` instead of only CSS, so Motion can correct them.

**Elements inside a scroll container animate from the wrong place.** Add `@layoutScroll` to the scrolling element. If that element doesn't animate its own layout, this isn't yet supported: ember-motion only creates the layout node `@layoutScroll` needs on elements with `@layout`, `@layoutId` or `@drag`.

**Shared elements in different components clash.** Namespace them with `<LayoutGroup @id>`.

**SVG elements don't animate.** Layout animations work on HTML elements. Animate SVG attributes directly instead.

## Related

- [`LayoutGroup`](/docs/layout-group)
- [`AnimatePresence`](/docs/animate-presence)
- [Reorder](/docs/reorder)

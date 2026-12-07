---
title: Exit animations
description: Animate elements as they're removed from the DOM with AnimatePresence and the @exit arg.
---

# Exit animations

When Glimmer stops rendering an element, say because an `{{#if}}` turns false or an item leaves an `{{#each}}`, the element is removed from the DOM immediately. There's no moment in between for it to animate out.

`<AnimatePresence>` provides that moment. Wrap the conditional content in it, give the motion elements inside an `@exit` target, and they'll animate to it before they're removed:

<EmberDemo name="exit-animations/toggle" title="Animating out" height="300px">

<<< @/demos/exit-animations/toggle.gts

</EmberDemo>

## How it works

`<AnimatePresence>` keeps track of the **top-level nodes** rendered in its block: whatever the `{{#if}}` or `{{#each}}` directly inside it renders. When one of them is removed, AnimatePresence holds on to it, runs the `@exit` animation of every motion element inside it, and removes it from the DOM once they've all finished.

```gjs
<AnimatePresence>
  {{#if this.isOpen}}
    <motion.div
      @initial={{hash opacity=0}}
      @animate={{hash opacity=1}}
      @exit={{hash opacity=0}}
    />
  {{/if}}
</AnimatePresence>
```

Two rules follow from this:

1. **AnimatePresence must stay rendered.** Put the condition inside it, not around it. If AnimatePresence itself is removed, it can't keep its children around.
2. **Exits are triggered by top-level nodes.** The conditional element should be a direct child of the block. A motion element nested deeper inside a removed node still runs its `@exit`; one removed on its own from deep inside a child that stays doesn't.

`@exit` accepts the same things as `@animate`: a target, a [variant label](/docs/variants), and a `transition` of its own:

```gjs
@exit={{hash opacity=0 x=-100 transition=(hash duration=0.2)}}
```

## Lists

Each item rendered by an `{{#each}}` inside AnimatePresence is its own child, so items animate out individually. Combine `@exit` with [`@layout`](/docs/layout-animations) and the remaining items slide smoothly into the gap. `@initial={{false}}` on AnimatePresence skips the enter animation of the items present on first render.

<EmberDemo name="exit-animations/notifications" title="Removing list items" height="360px">

<<< @/demos/exit-animations/notifications.gts

</EmberDemo>

## Swapping content

To replace one element with another (a slideshow, a step in a wizard, a route's content), render them from different branches, or key an `{{#each}}` so a new key means a new element. The old one exits while the new one enters. With `@mode="wait"`, the new element waits for the old one to finish exiting first:

```gjs
<AnimatePresence @mode="wait">
  {{#each (array this.currentSlide) key="id" as |slide|}}
    <motion.img
      src={{slide.src}}
      @initial={{hash opacity=0 x=50}}
      @animate={{hash opacity=1 x=0}}
      @exit={{hash opacity=0 x=-50}}
    />
  {{/each}}
</AnimatePresence>
```

## Going further

AnimatePresence has more options: `@mode` (`"sync"`, `"wait"` or `"popLayout"`), `@custom` for exit variants that depend on the latest state (like a slideshow's direction), and `@onExitComplete`. They're all covered in the [AnimatePresence reference](/docs/animate-presence).

## Related

- [AnimatePresence](/docs/animate-presence)
- [Layout animations](/docs/layout-animations)
- [Variants](/docs/variants)

---
title: How it works
description: A look inside ember-motion, how it adapts Motion's engine to Glimmer's rendering, run loop and lack of context, and the limitations that follow.
---

# How it works

You don't need to know any of this to use ember-motion. But when something behaves unexpectedly, a picture of what happens between your template and the screen helps. This page explains the main pieces and the trade-offs they bring.

## One engine, three frameworks

Motion is split in layers. At the bottom, `motion-dom` is framework-agnostic: animations, springs, gestures, the frame loop, and the **VisualElement**, an object that represents one animated element and knows how to read and write its values. Motion for React and Motion for Vue are thin layers that connect VisualElements to each framework's components and lifecycle.

ember-motion is that layer for Ember, built the same way as Motion for Vue. The animating, gesture recognition and layout projection are Motion's own code; ember-motion's job is to feed it arguments, tell it when elements arrive and leave, and give it the timing hooks React and Vue provide natively. Everything exported by the vanilla `motion` package is re-exported unchanged.

## One modifier behind everything

`<motion.div>`, `<Motion @tag>` and the `{{motion}}` modifier are the same thing. The components render an element and apply an internal motion modifier to it, passing their arguments along.

When the modifier installs, it creates a **MotionState** for the element, which owns its VisualElement. It reads every argument, which entangles them with autotracking, so a change to any tracked state an argument depends on updates the modifier. Values built with `(hash)` and `(array)` are deep-copied at that point, so Motion always receives fresh plain objects and can compare old and new targets reliably.

## Batched set-up in `afterRender`

Modifiers install **children first**: a child's modifier runs before its parent's. But Motion expects to be set up parents first, because a child looks up its parent's VisualElement to inherit variants, and animations should then start children first, as React's effects do.

So ember-motion doesn't set elements up as their modifiers install. It collects new states and flushes them together in Ember's `afterRender` queue, after Glimmer has rendered but still before the browser paints:

1. **Create**, parents first: find context, build each VisualElement and attach it to its parent.
2. **Mount**, children first: attach VisualElements to their DOM elements and write the first styles (`@initial`).
3. **Animate**, children first: start the animations to `@animate`.

Argument changes are batched into the same flush. The result is that you never see a frame with an element in the wrong state: `@initial` styles are applied before the first paint.

## Context through DOM markers

React and Vue pass configuration down the tree with context. Glimmer has no context API that modifiers can read, so `<MotionConfig>`, `<AnimatePresence>` and `<LayoutGroup>` use the DOM instead. Each renders a pair of empty comment nodes around its block:

```html
<!--motion:config-->
  <div class="box" style="transform: ..."></div>
<!--/motion:config-->
```

To find its providers, a motion element walks backwards through its previous siblings and up through its ancestors, collecting the blocks it sits inside and skipping blocks that have already closed. Comments are invisible to layout and CSS, so this doesn't affect how anything renders, though you'll see them in DevTools.

## Exit animations: putting elements back

In React, `AnimatePresence` keeps a removed child rendered until its exit animation finishes. Glimmer doesn't allow that: when an `{{#if}}` turns false, the DOM is removed *before* the modifier's destructor runs. By the time ember-motion hears an element is leaving, it's already gone.

So `<AnimatePresence>` watches its container with a `MutationObserver`. When one of its direct children is removed and contains elements with `@exit`, it:

1. Puts the removed node back exactly where it was.
2. Runs the exit animations of every motion element inside it.
3. Removes it for good once they've all finished, then calls `@onExitComplete`.

Glimmer no longer tracks the re-inserted node, so this doesn't disturb its bookkeeping. `@mode="wait"` holds entering children until exits finish, and `@mode="popLayout"` takes exiting elements out of the layout flow so siblings can animate into their place.

## Layout snapshots in the run loop

A layout animation needs two measurements: where an element was **before** the DOM changed, and where it is **after**. React takes the first in `getSnapshotBeforeUpdate`. Ember has no equivalent hook, so ember-motion uses the run loop.

At the start of every run loop, while elements with `@layout` or `@layoutId` are mounted, it schedules a task into a queue that runs before Glimmer re-renders. That task snapshots the layout of each layout element. After rendering, the `afterRender` flush tells Motion's projection tree that the update is done; Motion measures again and animates each element from its old box to its new one using transforms.

`@layoutDependency` limits the snapshots to elements whose dependency changed. Without it, every layout element is measured in every run loop that renders, which is why it matters for [performance](/docs/performance).

## Motion values outside Glimmer

Motion values passed to `@style` are subscribed to directly. Their changes are written to the DOM on Motion's frame loop, which runs on `requestAnimationFrame`, independently of Ember's run loop. That's what lets them change every frame without re-rendering. `<MotionText>` does the same for text: it renders a text node once and updates its contents directly.

The [hook equivalents](/docs/use-scroll) take a destroyable owner, usually the component, instead of relying on a component lifecycle. They subscribe when called and use `registerDestructor` to clean up.

## Limitations

These follow from the design above:

- **Providers must be DOM ancestors.** Context is found by walking the DOM, so content rendered elsewhere with `{{#in-element}}` (or a portal addon) doesn't see the `<MotionConfig>`, `<AnimatePresence>` or `<LayoutGroup>` it was written inside. Wrap the portalled content in its own provider.
- **Only direct children exit.** As in React, `<AnimatePresence>` animates the top-level nodes of its block as they're removed. An element removed from deeper inside a child that stays rendered disappears immediately.
- **Some configuration is read on creation.** A `<MotionConfig>`'s `@transition` and `@transformPagePoint` reach rendered elements when they change, but `@reducedMotion` and `@skipAnimations` are read when an element is set up, as in React.
- **Layout changes are detected in the run loop.** A layout animation runs when the change happens during an Ember render. Changes made outside Ember, like a CSS class toggled with plain DOM code or a window resize, aren't snapshotted beforehand and won't animate.
- **No server-rendered initial styles.** Modifiers don't run during FastBoot rendering, so `@initial` styles aren't in server-rendered HTML; they're applied when the app boots in the browser, before its first paint.
- **Animations aren't test waiters.** `settled()` doesn't wait for animations to finish. See [Testing](/docs/testing).

## Related

- [Performance](/docs/performance)
- [Testing](/docs/testing)
- [Coming from React or Vue](/docs/coming-from-react)
- [AnimatePresence](/docs/animate-presence)

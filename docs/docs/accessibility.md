---
title: Accessibility
description: Make animations in Ember apps accessible, by respecting reduced motion preferences, keeping gestures keyboard-friendly, and avoiding motion that causes discomfort.
---

# Accessibility

Motion helps people follow what's happening on screen: where a panel came from, which item was removed, what responded to their tap. But for some people, motion is a barrier. Large or unexpected movement can trigger dizziness, nausea and migraines in people with vestibular disorders, and constant motion makes it harder for many people to concentrate.

This guide covers the tools ember-motion gives you, and the habits that make animated interfaces work for everyone.

## Reduced motion

Operating systems let people ask for less motion: "Reduce motion" on macOS and iOS, "Show animations" on Windows, "Remove animations" on Android. Browsers expose it as the `prefers-reduced-motion` media query.

### Site-wide: `MotionConfig`

The simplest policy covers your whole app. Wrap the application template in [`<MotionConfig>`](/docs/motion-config) with `@reducedMotion="user"`:

```gjs
// app/templates/application.gjs
import { MotionConfig } from 'ember-motion';

<template>
  <MotionConfig @reducedMotion="user">
    {{outlet}}
  </MotionConfig>
</template>
```

When the device asks for reduced motion, every motion element inside skips **transform and layout animations**, jumping straight to the end, while **opacity and colour** still animate. Things still fade, so changes remain noticeable, but nothing slides, scales, spins or flies across the screen.

<EmberDemo name="accessibility/reduced-config" title='reducedMotion "never" vs "always"' height="280px">

<<< @/demos/accessibility/reduced-config.gts

</EmberDemo>

| `@reducedMotion` | Behaviour                                                                   |
| ---------------- | --------------------------------------------------------------------------- |
| `"never"`        | Default. Animate everything.                                                |
| `"user"`         | Follow the device setting.                                                  |
| `"always"`       | Always reduce, for instance from an in-app "reduce motion" preference.      |

::: tip
Offer an in-app setting too, for people who want less motion on your site without changing their whole device. Store the choice and pass `"always"` or `"user"` to `MotionConfig`. Settings are read when elements are created, so re-render the content below the config (or reload) when it changes.
:::

### Case by case: `useReducedMotion`

`MotionConfig` can't decide what a reduced version of a specific animation should look like. For that, read the preference with [`useReducedMotion`](/docs/use-reduced-motion) and choose an alternative:

```js
reducedMotion = useReducedMotion(this);

get enter() {
  // Fade in place instead of sliding in from off-screen.
  return this.reducedMotion.current ? { opacity: 0 } : { opacity: 0, x: '100%' };
}
```

Good candidates for alternatives:

- **Page and panel transitions:** crossfade instead of sliding.
- **Parallax and scroll-linked effects:** turn them off; keep content static.
- **Background video and decorative loops:** don't autoplay; show a still frame.
- **Attention-seeking animations** (shakes, bounces, pulsing): use colour, an icon or text instead.

### Imperative animations

`MotionConfig` applies to motion components and the `{{motion}}` modifier. [`useAnimate`](/docs/use-animate) follows the device setting on its own. For calls to the vanilla [`animate()`](/docs/animate), check the preference yourself and shorten or skip the animation:

```js
const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
animate(element, { x: 0 }, reduce ? { duration: 0 } : { type: 'spring' });
```

## Avoiding vestibular triggers

Even with reduced motion handled, prefer motion that's calm by default:

- **Keep movement small and related to the action.** An element growing from the button that opened it is reassuring; the whole page lurching is not.
- **Avoid large-scale zooms, spins and parallax**, especially effects where foreground and background move at different speeds.
- **Don't hijack scrolling.** Scroll-linked effects should follow the user's scroll, never take it over.
- **Let things settle.** Springs with lots of bounce, or long-running loops, keep the eye working. Use `bounce` sparingly on large elements.
- **Never flash.** Content must not flash more than three times a second ([WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold)).
- **Let people stop it.** Anything that moves automatically for more than five seconds needs a way to pause, stop or hide it ([WCAG 2.2.2](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide)).

## Gestures, focus and keyboards

### Tap and press

`@whileTap` and the `press()` function work with keyboards: when a motion element with `@whileTap` is focused, pressing Enter triggers the same animation and `@onTap` callbacks as a pointer. Elements that aren't focusable already are given `tabindex="0"` so keyboard users can reach them.

Focusability isn't the same as semantics, though. Screen readers announce a `<div>` as plain text. For anything that acts like a button, render a real button:

```hbs
<motion.button type="button" @whileTap={{hash scale=0.95}} {{on "click" this.save}}>
  Save
</motion.button>
```

### Focus

Give keyboard users the same feedback mouse users get. If an element reacts to `@whileHover`, it should usually react to `@whileFocus` too:

```hbs
<motion.a
  href="/pricing"
  @whileHover={{hash y=-2}}
  @whileFocus={{hash y=-2}}
>Pricing</motion.a>
```

Don't animate away the browser's focus outline. If you replace it with your own focus style, make sure it's clearly visible.

### Hover isn't available everywhere

Touch screens have no hover, and Motion ignores the emulated hover events touch devices fire. Never put essential information or actions only behind `@whileHover`.

### Drag

Dragging is hard or impossible for many people, including keyboard and switch users. Wherever something can be dragged, provide another way to do the same thing: buttons to reorder a list, arrow keys to move a slider, a close button on a swipe-to-dismiss sheet.

## Content and presence

- **Don't leave content invisible.** If an element starts at `opacity: 0` in `@initial` and only animates in on scroll (`@whileInView`), it should still be reachable by assistive technology. It is, as long as it's in the DOM, but avoid `visibility: hidden` or `display: none` in `@initial` for content people need.
- **Announce changes, not animations.** When `<AnimatePresence>` adds or removes something important, such as a toast or a validation message, put it in an `aria-live` region so screen readers announce it. The exit animation itself is invisible to them.
- **Move focus deliberately.** When a dialog animates in, move focus into it; when it animates out, return focus to the element that opened it.

## Related

- [`useReducedMotion`](/docs/use-reduced-motion)
- [`MotionConfig`](/docs/motion-config)
- [Gestures](/docs/gestures)
- [hover & press](/docs/hover-press)

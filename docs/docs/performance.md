---
title: Performance
description: Keep ember-motion animations smooth, with hardware-accelerated values, motion values that skip re-rendering, careful layout animations and batched DOM work.
---

# Performance

Smooth animation means producing a frame every 16ms, or every 8ms on 120Hz screens, without the main thread getting in the way. Motion does most of the work for you, but what you animate, and how you feed it values, still makes a big difference.

## What to animate

The browser draws a frame in three broad stages: **layout** (computing sizes and positions), **paint** (filling in pixels) and **composite** (assembling layers on the GPU). The fewer stages an animated value triggers, the cheaper it is:

| Values                                             | Triggers                          | Cost         |
| -------------------------------------------------- | --------------------------------- | ------------ |
| `transform` (`x`, `y`, `scale`, `rotate`, …), `opacity` | composite only                | Cheapest     |
| `filter`, `clip-path`                              | composite (paint in some cases)   | Cheap        |
| `background-color`, `color`, `box-shadow`, `border-radius` | paint                     | Moderate     |
| `width`, `height`, `top`, `left`, `margin`, `padding`, `font-size` | layout, paint, composite | Expensive |

Prefer transforms and opacity. To move something, animate `x` and `y` rather than `left` and `top`. To grow it, animate `scale`, or use a [layout animation](/docs/layout-animations), which animates size and position changes with transforms.

### Hardware acceleration

Motion runs animations of `opacity`, `transform`, `filter` and `clip-path` through the browser's Web Animations API where it can. Those animations run on the compositor, so they stay smooth even when the main thread is busy rendering a route or running your code.

Some things keep an animation on Motion's main-thread frame loop instead: `onUpdate` callbacks, `repeatType: "mirror"`, `repeatDelay`, inertia, and values Motion needs to compose itself, such as the independent transform shorthands on a motion component (`x`, `scale` and friends are combined into one `transform` each frame). That's still cheap, because no layout is involved, but it can stutter if the main thread is blocked for long.

## Skip re-rendering with motion values

Every change to `@tracked` state re-runs the templates and getters that read it. That's fine for a click, but not for something that changes every frame, like a drag position, a scroll offset or a timer.

[Motion values](/docs/motion-value) exist for this. Pass them to `@style` and Motion writes the change to the DOM directly on the next frame. Glimmer never knows, so nothing re-renders:

```gjs
export default class Parallax extends Component {
  scroll = useScroll(this);
  y = useTransform(this.scroll.scrollY, [0, 500], [0, -150]);

  <template>
    <motion.div class="hero-image" @style={{hash y=this.y}} />
  </template>
}
```

Common mistakes that bring re-renders back:

- Copying a motion value into `@tracked` state on every `"change"` event. Use [`<MotionText>`](/docs/motion-text) to display it, or update tracked state only when a threshold is crossed. See [`trackedValue`](/docs/tracked-value) for when bridging is appropriate.
- Setting tracked state from [`useAnimationFrame`](/docs/use-animation-frame) or a scroll listener.
- Building a new `@animate` target every time some unrelated tracked state changes. Targets are compared value by value, so an identical target doesn't restart an animation, but the template still re-runs.

## `will-change`

`will-change: transform` (or `opacity`) asks the browser to promote an element to its own compositor layer ahead of time, which can avoid a repaint when an animation starts:

```css
.card {
  will-change: transform;
}
```

Use it on elements that animate often, like a draggable or a carousel track. Don't apply it to everything: each layer costs memory, and too many can make performance worse.

## Layout animations

Layout animations (`@layout`, `@layoutId`) measure elements before and after Glimmer re-renders, then animate the difference with transforms. Measuring is the expensive part: it reads layout with `getBoundingClientRect()` for every element in the layout tree.

ember-motion takes the "before" measurement at the start of every run loop in which an element with `@layout` is mounted, because it can't know in advance which state change will move it. On a page with many layout elements and frequent unrelated updates, that adds up. Tell it what to watch with `@layoutDependency`:

```hbs
<motion.div @layout={{true}} @layoutDependency={{this.isExpanded}} />
```

With `@layoutDependency`, the element is only measured when that value changes. Other tips:

- Keep `@layout` on the elements that actually move, not on large containers.
- Use `@layout="position"` when only position changes, and `@layout="size"` when only size does.
- Group related elements with [`<LayoutGroup>`](/docs/layout-group) rather than giving everything `@layout`.
- Avoid animating layout while the page scrolls, if you can.

## Batching DOM work

Motion batches its reads and writes on one frame loop: every measurement first, then every style write. If your own code mixes DOM reads and writes, for instance measuring an element and then setting another's style in a loop, you can force the browser into repeated synchronous layouts.

Schedule your work in the right step of the same loop with [`frame`](/docs/frame):

```js
frame.read(() => {
  const height = panel.offsetHeight;
  frame.render(() => (shadow.style.height = `${height}px`));
});
```

## Many elements

- Animate a container instead of each child where you can: one transform on a list is cheaper than a hundred.
- Use [variants](/docs/variants) with `staggerChildren` (or `delayChildren: stagger()`) to orchestrate children from one parent.
- For very long lists, render only what's visible (virtualise), and only give `@layout` to the rows that need it.

## Measuring

Use your browser's performance tools to find what's slow before optimising. In Chrome DevTools' Performance panel, look for long tasks, purple "Layout" blocks during an animation (a sign of animating layout properties or thrashing), and green "Paint" blocks on every frame. The Rendering panel's "Paint flashing" highlights what's repainting.

## Related

- [Motion values](/docs/motion-value)
- [Layout animations](/docs/layout-animations)
- [`frame`](/docs/frame)
- [How it works](/docs/how-it-works)

---
title: Liquid glass
description: Refractive, translucent glass that moves like a liquid, built with CSS, SVG filters and ember-motion.
---

# Liquid glass

Translucent glass that bends what's behind it, and moves like a liquid: it stretches when it travels, squashes when it lands, swells when you press it, and merges and splits like droplets.

## How the material is built

The glass is plain CSS and SVG. Motion supplies the movement.

- **Frost and colour.** `backdrop-filter: blur() saturate()` over a faint white tint.
- **Rim light.** A stack of inset `box-shadow`s: a hairline all round, a bright edge on top, and a soft glow along the bottom.
- **Specular highlight.** A radial gradient whose position comes from motion values, joined into a CSS string with [useMotionTemplate](/docs/use-motion-template).
- **Refraction.** A small canvas paints a displacement map of the lens: red says how far to shift each pixel sideways, green says how far to shift it up or down. An inline SVG `<filter>` loads the map with `feImage` and feeds it to `feDisplacementMap`, and the element applies the filter with `backdrop-filter: url(#id)`. Because the filter is a `motion.feDisplacementMap`, its `scale` can be animated, so the refraction wobbles when the glass moves.

::: warning Refraction is Chromium only
Only Chromium browsers render an SVG filter through `backdrop-filter`. Safari and Firefox accept the CSS and then draw nothing, so `CSS.supports()` can't tell you. Each example checks for a Chromium engine and falls back to blur and saturate everywhere else. The motion is the same in every browser.
:::

Two things to know before you build your own:

- A glass element can only bend what is painted behind it *in the same backdrop root*. An ancestor with its own `backdrop-filter`, `filter`, `mask` or `opacity` cuts it off from the page. That is why the frosted bar below is a sibling layer of the droplet, not its parent.
- In our testing, rotating an element left gaps in its SVG backdrop filter in Chromium, while scaling and skewing rendered correctly. So the lens stretches with a `matrix()` instead of a rotation.

## Glass tab bar

A droplet with a shared `@layoutId` glides between tabs as a [layout animation](/docs/layout-animations). Its position is read every frame with [useAnimationFrame](/docs/use-animation-frame), then [useVelocity](/docs/use-velocity), [useTransform](/docs/use-transform) and a loose [useSpring](/docs/use-spring) turn its speed into stretch, so it wobbles to rest. Pressing a tab swells the droplet and deepens its refraction. [useScroll](/docs/use-scroll) on the feed shrinks the bar when you scroll down, and [AnimatePresence](/docs/animate-presence) with `@custom` slides each page in from the side you're heading to.

<EmberDemo name="examples/liquid-glass/tab-bar" title="Glass tab bar" height="620px">

<<< @/demos/examples/liquid-glass/tab-bar.gts

</EmberDemo>

## Liquid lens

Drag the lens around. `@drag` writes to `x` and `y` motion values, and [useVelocity](/docs/use-velocity) feeds a [useSpring](/docs/use-spring) that stretches the glass along its direction of travel and lets it jiggle when you let go. The same speed drives the filter's `scale`, so the image bends harder the faster you move. The highlight follows your pointer through [useMotionTemplate](/docs/use-motion-template).

<EmberDemo name="examples/liquid-glass/lens" title="Liquid lens" height="440px">

<<< @/demos/examples/liquid-glass/lens.gts

</EmberDemo>

## Liquid controls

A switch and a slider whose thumbs are solid at rest. Press one and `@whileTap` sends a [variant](/docs/variants) down to the glass inside it, which swells and turns clear, so you see the track refracted through it. The slider is a `@drag="x"` [gesture](/docs/gestures); [useVelocity](/docs/use-velocity) and [useSpring](/docs/use-spring) stretch both thumbs as they move, and [useTransform](/docs/use-transform) maps the slider to the colour of the lamp behind the panel.

<EmberDemo name="examples/liquid-glass/controls" title="Liquid controls" height="380px">

<<< @/demos/examples/liquid-glass/controls.gts

</EmberDemo>

## Morphing glass menu

The round button and the menu panel share a `@layoutId`, so one morphs into the other as a [layout animation](/docs/layout-animations), and [AnimatePresence](/docs/animate-presence) keeps the panel around long enough to morph back. A [motion value](/docs/motion-value) animated with [animate](/docs/animate) deepens the backdrop blur through [useMotionTemplate](/docs/use-motion-template), from clear glass to frosted, and the items stagger in with [variants](/docs/variants) and `@custom`.

<EmberDemo name="examples/liquid-glass/menu" title="Morphing glass menu" height="420px">

<<< @/demos/examples/liquid-glass/menu.gts

</EmberDemo>

## Gooey glass actions

One glass button splits into four droplets that peel away and merge back. Each droplet is an SVG circle on spring-driven [motion values](/docs/motion-value), started with [animate](/docs/animate) and a staggered delay. A goo filter (`feGaussianBlur`, then an alpha threshold with `feColorMatrix`) fuses the circles into one shape. That shape masks a `backdrop-filter` layer, which makes it glass, and a second filter draws its rim light with `feSpecularLighting`. [useSpring](/docs/use-spring) makes the parent gulp and the droplets swell on hover.

<EmberDemo name="examples/liquid-glass/gooey-actions" title="Gooey glass actions" height="420px">

<<< @/demos/examples/liquid-glass/gooey-actions.gts

</EmberDemo>

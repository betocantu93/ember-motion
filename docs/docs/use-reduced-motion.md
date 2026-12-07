---
title: useReducedMotion
description: Tracked state reflecting the device's reduced motion setting, for replacing movement with gentler alternatives.
---

# useReducedMotion

`useReducedMotion` tells you whether the user has asked their device to reduce motion. The result is tracked and updates live if they change the setting while your app is open.

```js
import { useReducedMotion } from 'ember-motion';

reducedMotion = useReducedMotion(this);
// this.reducedMotion.current: true or false
```

<EmberDemo name="use-reduced-motion/status" title="Adapting to reduced motion" height="300px">

<<< @/demos/use-reduced-motion/status.gts

</EmberDemo>

To try it, turn on "Reduce motion" in your operating system's accessibility settings (or emulate `prefers-reduced-motion` in your browser's developer tools) and press **Toggle** again.

## Usage

Pass an owner, usually the component, so the media query listener is removed when it's destroyed. Then read `current` wherever you decide what to animate:

```gjs
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useReducedMotion } from 'ember-motion';

export default class Sidebar extends Component {
  reducedMotion = useReducedMotion(this);

  get closed() {
    // A fade instead of a slide across the screen.
    return this.reducedMotion.current ? { opacity: 0 } : { x: '-100%' };
  }

  <template>
    <motion.aside @animate={{if @isOpen (hash x=0 opacity=1) this.closed}} />
  </template>
}
```

Because `current` is tracked, getters and templates that read it update when the setting changes.

### What to change

Reduced motion doesn't mean no animation. Keep feedback that helps people understand what happened, and remove motion that's large, fast, or not tied to their action:

- Replace movement (`x`, `y`) and scaling with opacity or colour changes.
- Turn off parallax, autoplaying background video, and scroll-linked effects that move content.
- Shorten or remove decorative loops.

See the [accessibility guide](/docs/accessibility) for more.

### Applying it everywhere: `MotionConfig`

For a site-wide policy, you don't have to check the flag in every component. Wrap your application in [`<MotionConfig @reducedMotion="user">`](/docs/motion-config) and every motion element inside it will skip transform and layout animations when the device asks for reduced motion, while still animating opacity and colour:

```hbs
{{! application.gjs }}
<MotionConfig @reducedMotion="user">
  {{outlet}}
</MotionConfig>
```

Use `useReducedMotion` alongside it for the cases `MotionConfig` can't decide for you, like replacing a slide with a fade, or pausing a video.

## API

`useReducedMotion(owner?)` returns an object with:

| Member    | Type      | Description                                                           |
| --------- | --------- | --------------------------------------------------------------------- |
| `current` | `boolean` | Whether the device prefers reduced motion. Tracked, updates live.     |

Without an owner, the media query listener is never removed; pass one in components.

## Related

- [Accessibility](/docs/accessibility)
- [`MotionConfig`](/docs/motion-config)

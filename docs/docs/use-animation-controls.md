---
title: useAnimationControls
description: Imperative controls passed to @animate, to start, stop and set animations on one or many motion elements from code.
---

# useAnimationControls

`useAnimationControls` creates an animation controller you pass to `@animate` in place of a target. Instead of animating when its arguments change, the element then animates when you call `controls.start()`, and every element given the same controls animates together.

```js
import { useAnimationControls } from 'ember-motion';

controls = useAnimationControls(this);
```

```hbs
<motion.div @animate={{this.controls}} />
```

<EmberDemo name="use-animation-controls/orchestrate" title="Orchestrating several elements" height="280px">

<<< @/demos/use-animation-controls/orchestrate.gts

</EmberDemo>

::: tip
Most animations are clearer as state: `@animate={{if this.isOpen "open" "closed"}}` with [variants](/docs/variants). Reach for controls when the trigger isn't state, like "shake when the form is rejected", or when you need to `await` one animation before starting another.
:::

## Usage

Create the controls with the component as owner, then pass them to `@animate` on as many motion components (or `{{motion}}` modifiers) as you like:

```gjs
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { motion, useAnimationControls } from 'ember-motion';

export default class LoginForm extends Component {
  controls = useAnimationControls(this);

  submit = async (event) => {
    event.preventDefault();
    if (!(await this.args.onLogin())) {
      this.controls.start({ x: [0, -12, 12, -8, 8, 0], transition: { duration: 0.4 } });
    }
  };

  <template>
    <motion.form @animate={{this.controls}} {{on "submit" this.submit}}>...</motion.form>
  </template>
}
```

`@initial` still applies when the element mounts. After that, nothing animates until you call `start()`.

### Starting animations

`start()` accepts a target, a variant label, or a list of labels, and returns a promise that resolves when every subscribed element has finished:

```js
await this.controls.start({ opacity: 1, transition: { duration: 0.3 } });
await this.controls.start('visible');
await this.controls.start(['visible', 'highlighted']);
```

A second argument overrides the transition for this call:

```js
this.controls.start('visible', { duration: 2 });
```

Variant labels propagate to children that define the same variants, so one call on a list's controls can stagger its items with `staggerChildren`, as with any [variants](/docs/variants).

### Dynamic starts

Pass a function to compute a target for each element. It receives the element's `@custom` value, which makes per-element delays and offsets easy:

```hbs
{{#each this.items as |item index|}}
  <motion.li @animate={{this.controls}} @custom={{index}} />
{{/each}}
```

```js
this.controls.start((index) => ({
  opacity: 1,
  transition: { delay: index * 0.1 },
}));
```

### Setting and stopping

`set()` jumps every subscribed element to a target or variant, without animating. `stop()` stops whatever is running, leaving elements where they are:

```js
this.controls.stop();
this.controls.set({ x: 0, rotate: 0 });
this.controls.set('hidden');
```

When the owner is destroyed, running animations are stopped.

### `useAnimation`

`useAnimation` is an alias of `useAnimationControls`, kept for code ported from older framer-motion versions. `animationControls()` creates controls without an owner; call `controls.stop()` yourself when you're done with them.

## API

| Method                          | Description                                                                                         |
| ------------------------------- | --------------------------------------------------------------------------------------------------- |
| `start(definition, transition?)`| Animate every subscribed element to a target, label, labels, or `(custom) => target`. Returns a promise. |
| `set(definition)`               | Jump every subscribed element to a target or label.                                                 |
| `stop()`                        | Stop every running animation on subscribed elements.                                                |

## Related

- [Variants](/docs/variants)
- [`useAnimate`](/docs/use-animate)
- [The motion component](/docs/motion-component)

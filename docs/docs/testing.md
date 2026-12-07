---
title: Testing
description: How to write fast, reliable tests for Ember apps that use ember-motion, by skipping animations, waiting for frames, and awaiting animation callbacks.
---

# Testing

Animations take time, and tests shouldn't. This guide covers making animations instant in tests, how ember-motion's timing relates to `settled()`, and how to test an animation when you do want it to run.

## How animations relate to `settled()`

`await settled()` (and every helper that uses it, like `click` and `render`) waits for Ember's run loop, pending timers, AJAX and registered test waiters. **Animations aren't test waiters.** ember-motion starts them before the browser paints, then Motion drives them on `requestAnimationFrame`, so when `settled()` resolves:

- The DOM is rendered and every motion element is mounted, with its `@initial` styles applied.
- Animations have **started**, but haven't finished. Values are still at or near their starting point.
- Exit animations inside `<AnimatePresence>` are running, so exiting elements are still in the DOM.

This is deliberate: an app that loops an animation forever (a spinner, `useTime`) would otherwise never settle.

## Skipping animations

Most tests care about where things end up, not how they got there. Make every animation complete instantly and your tests stay fast and deterministic.

### In one test: `MotionConfig`

Wrap what you render in `<MotionConfig @skipAnimations={{true}}>`. Every motion element inside jumps straight to its targets, and its callbacks, like `@onAnimationComplete`, still fire:

```gjs
import { MotionConfig } from 'ember-motion';

await render(
  <template>
    <MotionConfig @skipAnimations={{true}}>
      <Drawer @isOpen={{true}} />
    </MotionConfig>
  </template>,
);
```

### In every test: `MotionGlobalConfig`

To skip animations across the whole test suite, including those started with `animate()`, `useAnimate` and other vanilla functions, set Motion's global flag in `tests/test-helper.js`:

```js
import { MotionGlobalConfig } from 'ember-motion';

MotionGlobalConfig.skipAnimations = true;
```

Tests that want real animations can switch it off and back on:

```js
hooks.beforeEach(() => (MotionGlobalConfig.skipAnimations = false));
hooks.afterEach(() => (MotionGlobalConfig.skipAnimations = true));
```

### In the app: a test-only wrapper

If you'd rather configure it in one place in the app, wrap the application template in a `MotionConfig` whose setting comes from the environment:

```gjs
// app/templates/application.gjs
import { MotionConfig } from 'ember-motion';
import { isTesting } from '@embroider/macros';

const skipAnimations = isTesting();

<template>
  <MotionConfig @skipAnimations={{skipAnimations}} @reducedMotion="user">
    {{outlet}}
  </MotionConfig>
</template>
```

::: warning
`MotionConfig` settings are read when a motion element is created. Changing `@skipAnimations` later doesn't affect elements that are already rendered.
:::

## Waiting for a frame

Skipped animations still finish on Motion's frame loop, not synchronously. After `settled()`, wait for one animation frame before asserting on styles:

```js
// tests/helpers/frame.js
export function nextFrame() {
  return new Promise((resolve) => requestAnimationFrame(() => resolve()));
}
```

```js
await click('[data-test-toggle]');
await nextFrame();
assert.dom('[data-test-drawer]').hasStyle({ transform: 'matrix(1, 0, 0, 1, 300, 0)' });
```

The same applies to exit animations: with animations skipped, an element removed inside `<AnimatePresence>` leaves the DOM a frame after `settled()`.

::: tip
Assert on what users see, not on implementation details. `assert.dom(...).doesNotExist()` after an exit, or `isVisible()`, is usually more robust than comparing transform matrices.
:::

## Testing real animations

Sometimes the animation is the behaviour under test. Then wait for it to finish rather than sleeping for a fixed time.

### Waiting for a callback

`@onAnimationComplete` is called when an element's animation finishes. Resolve a promise from it:

```gjs
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';
import { nextFrame } from '../helpers/frame';

module('Integration | animated badge', function (hooks) {
  setupRenderingTest(hooks);

  test('it slides in', async function (assert) {
    let finish;
    const finished = new Promise((resolve) => (finish = resolve));

    await render(
      <template>
        <motion.div
          data-test-badge
          @initial={{hash x=-100 opacity=0}}
          @animate={{hash x=0 opacity=1}}
          @transition={{hash duration=0.1}}
          @onAnimationComplete={{finish}}
        />
      </template>,
    );

    // render() has settled: the animation has started, but not finished.
    await finished;
    await nextFrame();

    assert.dom('[data-test-badge]').hasStyle({ opacity: '1', transform: 'none' });
  });
});
```

Keep durations in tests short (`0.1` seconds or less) so a test that waits for a real animation is still quick.

### Polling with `waitUntil`

`waitUntil` from `@ember/test-helpers` re-checks a condition until it's true, or times out. It suits cases where there's no callback to hook into, like an exit animation:

```js
import { waitUntil } from '@ember/test-helpers';

await click('[data-test-close]');
await waitUntil(() => !document.querySelector('[data-test-modal]'), { timeout: 1000 });
```

### Imperative animations

`animate()` and the scoped `animate` from `useAnimate` return controls that are also promises. If a component exposes them (or awaits them in an action that the test can await), the test can wait for exactly that animation.

## Gestures

Gestures respond to pointer events, which `@ember/test-helpers` can dispatch with `triggerEvent`. Hover and press listen for `pointerenter`/`pointerleave` and `pointerdown`/`pointerup` with a primary mouse pointer:

```js
await triggerEvent('[data-test-card]', 'pointerenter', { pointerType: 'mouse' });
await nextFrame();
```

Drag gestures need a sequence of `pointerdown`, `pointermove` and `pointerup` events with coordinates, dispatched over several frames. For complex drag interactions, a browser-level test (for example with Playwright) is often simpler and closer to what users do.

## Related

- [`MotionConfig`](/docs/motion-config)
- [How it works](/docs/how-it-works)
- [`useAnimate`](/docs/use-animate)

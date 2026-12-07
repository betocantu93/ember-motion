---
title: hover & press
description: Motion's hover() and press() gesture functions, for robust hover and press handling with keyboard support, from Ember modifiers.
---

# hover & press

`hover()` and `press()` are Motion's vanilla gesture recognisers. They're what `@whileHover` and `@whileTap` use under the hood, and you can use them directly on any element.

```js
import { hover, press } from 'ember-motion';

hover('.card', (element) => {
  console.log('hover start');
  return () => console.log('hover end');
});

press('button', (element) => {
  console.log('press start');
  return (event, { success }) => console.log(success ? 'pressed' : 'cancelled');
});
```

They're more than `pointerenter` and `pointerdown` listeners: `hover()` ignores emulated hover events on touch devices, and `press()` filters out secondary buttons and multi-touch, makes elements keyboard-accessible, and tells you whether a press ended on the element or was cancelled.

<EmberDemo name="hover-press/gestures" title="hover() and press() in a modifier" height="260px">

<<< @/demos/hover-press/gestures.gts

</EmberDemo>

## Using them in Ember

Both functions return a cleanup function, so they fit a function-based modifier from [ember-modifier](https://github.com/ember-modifier/ember-modifier):

```js
import { modifier } from 'ember-modifier';
import { animate, hover } from 'ember-motion';

// <img {{lift}} />
export const lift = modifier((element) =>
  hover(element, () => {
    animate(element, { y: -4, boxShadow: '0 12px 24px rgba(0,0,0,.2)' });
    return () => animate(element, { y: 0, boxShadow: '0 0 0 rgba(0,0,0,0)' });
  }),
);
```

On `motion` components, prefer the declarative gesture arguments: [`@whileHover`, `@whileTap` and `@whileFocus`](/docs/gestures), with callbacks like `@onHoverStart` and `@onTap`.

## hover()

```js
hover(elementOrSelector, onHoverStart, options?)
```

`onHoverStart(element, event)` is called when a pointer enters an element. Return a function to be called with the `pointerleave` event when the hover ends.

Hover events from touch input are ignored, since touch devices fire them inconsistently after a tap. If a drag is in progress, hovers don't start. And if a hover ends while the element is pressed, the end is deferred until the press is released.

## press()

```js
press(elementOrSelector, onPressStart, options?)
```

`onPressStart(element, event)` is called when a press starts, from a primary pointer or from the Enter key on a focused element. Return a function to be called when the press ends:

```js
press(button, (element) => {
  animate(element, { scale: 0.9 });
  return (event, { success }) => {
    animate(element, { scale: 1 });
    if (success) submit();
  };
});
```

`success` is `true` when the press is released on the element, and `false` when it was cancelled, by releasing outside or by `pointercancel`.

### Keyboard accessibility

Elements that aren't natively focusable get `tabindex="0"`, so they can be reached with the keyboard. While focused, Enter starts and ends a press just as a pointer would. Still prefer real `<button>` elements for actions: they come with the right semantics for assistive technology.

### Long press, multi-press and repeat

The start callback can return an object of handlers instead of a function, to work with the `hold`, `count` and `repeat` options:

```js
// Hold for half a second to delete.
press(
  element,
  () => ({
    onHold: (progress) => (ring.style.strokeDashoffset = 1 - progress),
    onActive: () => deleteItem(),
    onComplete: (event, { success }) => reset(),
  }),
  { hold: 0.5 },
);

// Double press.
press(element, () => (event, { success }) => success && zoom(), { count: 2 });
```

| Handler       | Called                                                                             |
| ------------- | ---------------------------------------------------------------------------------- |
| `onComplete`  | When the gesture ends, with `(event, { success })`.                                |
| `onActive`    | Once, when the final press is down (and held for `hold`, if set).                  |
| `onHold`      | Every frame while the final press is held, with progress from `0` to `1`.          |
| `onRepeat`    | Every `repeat` seconds while held, with the repeat count.                          |

### Options

| Name              | Type      | Default | Description                                                                   |
| ----------------- | --------- | ------- | ----------------------------------------------------------------------------- |
| `count`           | `number`  | `1`     | Consecutive presses needed for success, e.g. `2` for a double press.          |
| `countTimeout`    | `number`  | `0.3`   | Maximum seconds between presses for them to count together.                   |
| `hold`            | `number`  | `0`     | Seconds the final press must be held (a long press).                          |
| `repeat`          | `number`  | -       | While held, repeat every this many seconds.                                   |
| `stopPropagation` | `boolean` | `false` | Stop this press from also starting presses on ancestor elements.              |
| `passive`         | `boolean` | `true`  | Use passive event listeners.                                                  |
| `once`            | `boolean` | `false` | Only respond to the first gesture.                                            |

`hover()` accepts `passive` and `once`.

**Both return** a function that removes the gesture listeners.

## Related

- [Gestures](/docs/gestures)
- [`animate()`](/docs/animate)
- [Accessibility](/docs/accessibility)

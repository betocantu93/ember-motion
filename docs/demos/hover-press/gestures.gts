import { modifier } from 'ember-modifier';
import { animate, hover, press } from 'ember-motion';

// hover() and press() return cleanup functions, so they fit a modifier.
const gestures = modifier((element: HTMLElement) => {
  const stopHover = hover(element, (target) => {
    animate(target, { scale: 1.1 }, { type: 'spring', bounce: 0.4 });
    return () => animate(target, { scale: 1 });
  });
  const stopPress = press(element, (target) => {
    animate(target, { scale: 0.85, rotate: 8 }, { duration: 0.1 });
    return (_event, { success }) =>
      animate(
        target,
        { scale: success ? 1.1 : 1, rotate: 0 },
        { type: 'spring', bounce: 0.5 },
      );
  });
  return () => {
    stopHover();
    stopPress();
  };
});

<template>
  <div class="stage-row">
    <button
      type="button"
      class="box"
      style="border: 0; cursor: pointer"
      {{gestures}}
    >Press</button>
    <button
      type="button"
      class="box alt"
      style="border: 0; cursor: pointer"
      {{gestures}}
    >Me</button>
  </div>
</template>

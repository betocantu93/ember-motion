import { modifier } from 'ember-modifier';
import {
  motionValue,
  styleEffect,
  springValue,
  transformValue,
} from 'ember-motion';

// Plain motion values, created per element by a modifier and bound to its
// style with styleEffect(). No component, no tracked state.
const follower = modifier((area: HTMLElement) => {
  const dot = area.querySelector<HTMLElement>('.ball')!;
  const x = motionValue(0);
  const y = motionValue(0);
  const springX = springValue(x, { stiffness: 200, damping: 18 });
  const springY = springValue(y, { stiffness: 200, damping: 18 });
  const scale = transformValue(
    () => 1 + Math.min(Math.abs(x.get() - springX.get()) / 120, 0.6),
  );

  const stopStyle = styleEffect(dot, { x: springX, y: springY, scale });

  const onMove = (event: PointerEvent) => {
    const rect = area.getBoundingClientRect();
    x.set(event.clientX - rect.left - rect.width / 2);
    y.set(event.clientY - rect.top - rect.height / 2);
  };
  area.addEventListener('pointermove', onMove);

  return () => {
    area.removeEventListener('pointermove', onMove);
    stopStyle();
    [x, y, springX, springY, scale].forEach((value) => value.destroy());
  };
});

<template>
  <div class="drag-area" style="cursor: crosshair" {{follower}}>
    <div class="ball"></div>
    <small style="position: absolute; bottom: 10px; opacity: 0.6">Move your
      pointer here</small>
  </div>
</template>

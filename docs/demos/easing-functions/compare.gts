import { on } from '@ember/modifier';
import {
  animate,
  cubicBezier,
  steps,
  mirrorEasing,
  easeIn,
  spring,
} from 'ember-motion';

const easings = [
  { label: '"linear"', options: { ease: 'linear' } },
  { label: '"easeInOut"', options: { ease: 'easeInOut' } },
  { label: '"backOut"', options: { ease: 'backOut' } },
  { label: 'cubicBezier', options: { ease: cubicBezier(0.7, 0, 0.3, 1) } },
  { label: 'steps(6)', options: { ease: steps(6) } },
  { label: 'mirrorEasing(easeIn)', options: { ease: mirrorEasing(easeIn) } },
  { label: 'spring', options: { type: spring, bounce: 0.5 } },
] as const;

function play(event: MouseEvent) {
  const stage = (event.currentTarget as HTMLElement).closest('.stage-col')!;
  const balls = stage.querySelectorAll<HTMLElement>('.ball');
  balls.forEach((ball, i) => {
    const goRight = ball.dataset.side !== 'right';
    ball.dataset.side = goRight ? 'right' : 'left';
    animate(
      ball,
      { x: goRight ? 220 : 0 },
      { duration: 1, ...easings[i]!.options },
    );
  });
}

<template>
  <div
    class="stage-col"
    style="--demo-gap: 8px; align-items: stretch; width: min(100%, 420px)"
  >
    {{#each easings as |easing|}}
      <div style="display: flex; align-items: center; gap: 12px">
        <code
          style="width: 170px; font-size: 12px; flex: none"
        >{{easing.label}}</code>
        <div class="ball sm"></div>
      </div>
    {{/each}}
    <button
      type="button"
      class="btn primary"
      style="align-self: center; margin-top: 8px"
      {{on "click" play}}
    >Play</button>
  </div>
</template>

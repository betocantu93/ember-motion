import { array } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { frame, cancelFrame } from 'ember-motion';

// Read every bar's layout first, then write every bar's style, in the same
// frame. Interleaving reads and writes would force a layout per bar.
const equalizer = modifier((row: HTMLElement) => {
  const bars = [...row.querySelectorAll<HTMLElement>('.bar')];
  let heights: number[] = [];

  const read = () => {
    heights = bars.map((bar) => bar.offsetHeight);
  };
  const render = ({ timestamp }: { timestamp: number }) => {
    bars.forEach((bar, i) => {
      const wave = Math.sin(timestamp / 300 + i * 0.6);
      bar.style.transform = `scaleY(${0.35 + 0.65 * Math.abs(wave)})`;
      bar.title = `${heights[i]}px tall`;
    });
  };

  // `true` keeps the callbacks running every frame until cancelled.
  frame.read(read, true);
  frame.render(render, true);
  return () => {
    cancelFrame(read);
    cancelFrame(render);
  };
});

<template>
  <div class="stage-row" style="--demo-gap: 8px; height: 140px" {{equalizer}}>
    {{#each (array 1 2 3 4 5 6 7 8 9) as |n|}}
      <div
        class="bar"
        data-n={{n}}
        style="width: 18px; height: 120px; border-radius: 9px; background: var(--em-gradient); transform-origin: bottom"
      ></div>
    {{/each}}
  </div>
</template>

import { array } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { animate, scroll } from 'ember-motion';

// Link an animation to the scroll position of the element this is attached
// to. scroll() returns a cleanup function, which the modifier returns too.
const scrollLinked = modifier((container: HTMLElement) => {
  const bar = container.parentElement!.querySelector('.progress')!;
  const wheel = container.parentElement!.querySelector('.wheel')!;
  const stopBar = scroll(animate(bar, { scaleX: [0, 1] }, { ease: 'linear' }), {
    container,
  });
  const stopWheel = scroll(
    (progress: number) =>
      ((wheel as HTMLElement).style.transform = `rotate(${progress * 720}deg)`),
    { container },
  );
  return () => {
    stopBar();
    stopWheel();
  };
});

<template>
  <div class="stage-col" style="width: min(100%, 360px)">
    <div class="stage-row" style="width: 100%; --demo-gap: 14px">
      <div
        style="flex: 1; height: 8px; border-radius: 4px; background: rgba(255, 90, 31, 0.12); overflow: hidden"
      >
        <div
          class="progress"
          style="height: 100%; background: var(--em-gradient); transform-origin: left; transform: scaleX(0)"
        ></div>
      </div>
      <div class="box sm wheel">↻</div>
    </div>
    <div
      class="card"
      style="width: 100%; height: 180px; overflow-y: auto"
      {{scrollLinked}}
    >
      {{#each (array 1 2 3 4 5 6 7 8) as |n|}}
        <p>Paragraph
          {{n}}. Keep scrolling: the bar fills and the wheel turns with the
          scroll position.</p>
      {{/each}}
    </div>
  </div>
</template>

import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { animate } from 'ember-motion';

// A reusable modifier: pops the element in when it's inserted, and stops
// the animation if the element is removed first.
const popIn = modifier((element: HTMLElement, [delay = 0]: [number?]) => {
  const animation = animate(
    element,
    { opacity: [0, 1], scale: [0.4, 1] },
    { type: 'spring', bounce: 0.45, delay },
  );
  return () => animation.stop();
});

export default class Modifier extends Component {
  spin = (event: MouseEvent) => {
    const box = (event.currentTarget as HTMLElement).previousElementSibling!;
    animate(box, { rotate: [0, 360] }, { duration: 0.8, ease: 'easeInOut' });
  };

  <template>
    <div class="stage-row">
      <div class="box" {{popIn}}></div>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.spin}}
      >Spin</button>
      <div class="ball alt" {{popIn 0.2}}></div>
    </div>
  </template>
}

import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const eases = [
  { label: 'linear', ease: 'linear' },
  { label: 'easeIn', ease: 'easeIn' },
  { label: 'easeOut', ease: 'easeOut' },
  { label: 'backOut', ease: 'backOut' },
  { label: '[.17, .67, .83, .67]', ease: [0.17, 0.67, 0.83, 0.67] },
];

export default class Easing extends Component {
  @tracked isRight = false;

  toggle = () => (this.isRight = !this.isRight);

  <template>
    <div
      class="stage-col"
      style="gap: 14px; align-items: stretch; width: 380px"
    >
      {{#each eases as |e|}}
        <div style="display: flex; align-items: center; gap: 12px">
          <code style="width: 150px; font-size: 12px">{{e.label}}</code>
          <motion.div
            class="ball sm"
            @animate={{hash x=(if this.isRight 180 0)}}
            @transition={{hash duration=1 ease=e.ease}}
          />
        </div>
      {{/each}}
      <button
        type="button"
        class="btn primary"
        style="align-self: center"
        {{on "click" this.toggle}}
      >
        Animate
      </button>
    </div>
  </template>
}

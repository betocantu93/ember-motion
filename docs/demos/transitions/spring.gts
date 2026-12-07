import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Spring extends Component {
  @tracked isRight = false;
  @tracked bounce = 0.4;

  toggle = () => (this.isRight = !this.isRight);
  setBounce = (event: Event) =>
    (this.bounce = Number((event.target as HTMLInputElement).value));

  <template>
    <div class="stage-col" style="gap: 28px">
      <motion.div
        class="ball"
        @animate={{hash x=(if this.isRight 120 -120)}}
        @transition={{hash type="spring" visualDuration=0.5 bounce=this.bounce}}
      />
      <label
        style="display: flex; gap: 12px; align-items: center; font-size: 13px"
      >
        bounce:
        {{this.bounce}}
        <input
          type="range"
          min="0"
          max="1"
          step="0.05"
          value={{this.bounce}}
          {{on "input" this.setBounce}}
        />
      </label>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Animate</button>
    </div>
  </template>
}

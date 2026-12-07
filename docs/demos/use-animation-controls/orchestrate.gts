import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { motion, useAnimationControls } from 'ember-motion';

const items = [0, 1, 2, 3, 4];

export default class Orchestrate extends Component {
  controls = useAnimationControls(this);

  wave = async () => {
    await this.controls.start((i: number) => ({
      y: [0, -40, 0],
      transition: { delay: i * 0.08, duration: 0.5 },
    }));
    this.controls.start({ rotate: 360, transition: { duration: 0.6 } });
  };

  reset = () => {
    this.controls.stop();
    this.controls.set({ y: 0, rotate: 0 });
  };

  <template>
    <div class="stage-col">
      <div class="stage-row" style="--demo-gap: 14px">
        {{#each items as |i|}}
          <motion.div class="box sm" @animate={{this.controls}} @custom={{i}} />
        {{/each}}
      </div>
      <div class="stage-row">
        <button
          type="button"
          class="btn primary"
          {{on "click" this.wave}}
        >Start</button>
        <button
          type="button"
          class="btn"
          {{on "click" this.reset}}
        >Reset</button>
      </div>
    </div>
  </template>
}

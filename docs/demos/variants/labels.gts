import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const variants = {
  resting: { scale: 1, rotate: 0, borderRadius: '22%' },
  excited: { scale: 1.2, rotate: 90, borderRadius: '50%' },
};

export default class Labels extends Component {
  @tracked mood = 'resting';

  toggle = () => (this.mood = this.mood === 'resting' ? 'excited' : 'resting');

  <template>
    <div class="stage-col" style="gap: 32px">
      <motion.div
        class="box"
        @variants={{variants}}
        @initial={{false}}
        @animate={{this.mood}}
      />
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        animate="{{this.mood}}"
      </button>
    </div>
  </template>
}

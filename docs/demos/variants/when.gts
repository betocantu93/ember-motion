import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const card = {
  hidden: { opacity: 0.2, scale: 0.9, transition: { when: 'afterChildren' } },
  visible: {
    opacity: 1,
    scale: 1,
    transition: { when: 'beforeChildren', staggerChildren: 0.15 },
  },
};

const dot = {
  hidden: { opacity: 0, y: 20 },
  visible: { opacity: 1, y: 0 },
};

export default class When extends Component {
  @tracked isVisible = true;

  toggle = () => (this.isVisible = !this.isVisible);

  <template>
    <div class="stage-col">
      <motion.div
        class="card stage-row"
        style="--demo-gap: 12px; height: 90px"
        @variants={{card}}
        @initial="hidden"
        @animate={{if this.isVisible "visible" "hidden"}}
      >
        <motion.div class="ball sm" @variants={{dot}} />
        <motion.div class="ball sm" @variants={{dot}} />
        <motion.div class="ball sm" @variants={{dot}} />
      </motion.div>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Toggle</button>
    </div>
  </template>
}

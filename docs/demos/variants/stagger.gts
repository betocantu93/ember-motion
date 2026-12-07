import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const list = {
  open: { transition: { staggerChildren: 0.07, delayChildren: 0.1 } },
  closed: { transition: { staggerChildren: 0.05, staggerDirection: -1 } },
};

const item = {
  open: { opacity: 1, x: 0 },
  closed: { opacity: 0, x: -40 },
};

const fruits = ['Tomato', 'Cucumber', 'Cheese', 'Lettuce', 'Onion'];

export default class Stagger extends Component {
  @tracked isOpen = true;

  toggle = () => (this.isOpen = !this.isOpen);

  <template>
    <div class="stage-col">
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        {{if this.isOpen "Close" "Open"}}
      </button>
      <motion.ul
        class="list"
        @initial="closed"
        @animate={{if this.isOpen "open" "closed"}}
        @variants={{list}}
      >
        {{#each fruits as |fruit|}}
          <motion.li class="list-item" @variants={{item}}>{{fruit}}</motion.li>
        {{/each}}
      </motion.ul>
    </div>
  </template>
}

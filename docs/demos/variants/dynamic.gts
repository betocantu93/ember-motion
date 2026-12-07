import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const variants = {
  hidden: { opacity: 0, y: 30 },
  // A function receives each element's `@custom` value.
  visible: (index: number) => ({
    opacity: 1,
    y: 0,
    transition: { delay: index * 0.15 },
  }),
};

export default class Dynamic extends Component {
  @tracked isVisible = true;

  toggle = () => (this.isVisible = !this.isVisible);

  <template>
    <div class="stage-col">
      <div class="stage-row">
        {{#each (array 0 1 2 3) as |index|}}
          <motion.div
            class="box sm"
            @custom={{index}}
            @variants={{variants}}
            @initial="hidden"
            @animate={{if this.isVisible "visible" "hidden"}}
          />
        {{/each}}
      </div>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Toggle</button>
    </div>
  </template>
}

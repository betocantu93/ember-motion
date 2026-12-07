import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

export default class Toggle extends Component {
  @tracked isVisible = true;

  toggle = () => (this.isVisible = !this.isVisible);

  <template>
    <div
      class="stage-col"
      style="height: 220px; justify-content: space-between"
    >
      <div style="height: 120px; display: grid; place-items: center">
        <AnimatePresence @initial={{false}}>
          {{#if this.isVisible}}
            <motion.div
              class="box"
              @initial={{hash opacity=0 scale=0}}
              @animate={{hash opacity=1 scale=1}}
              @exit={{hash opacity=0 scale=0}}
            />
          {{/if}}
        </AnimatePresence>
      </div>
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        {{if this.isVisible "Hide" "Show"}}
      </button>
    </div>
  </template>
}

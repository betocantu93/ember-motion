import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

export default class ExitToggle extends Component {
  @tracked isVisible = true;

  toggle = () => (this.isVisible = !this.isVisible);

  <template>
    <div
      class="stage-col"
      style="height: 220px; justify-content: space-between"
    >
      <div style="height: 140px; display: grid; place-items: center">
        <AnimatePresence>
          {{#if this.isVisible}}
            <motion.div
              class="box lg"
              @initial={{hash opacity=0 scale=0.5 rotate=-30}}
              @animate={{hash opacity=1 scale=1 rotate=0}}
              @exit={{hash opacity=0 scale=0.5 rotate=30}}
              @transition={{hash type="spring" visualDuration=0.4 bounce=0.3}}
            />
          {{/if}}
        </AnimatePresence>
      </div>
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        {{if this.isVisible "Remove" "Add"}}
      </button>
    </div>
  </template>
}

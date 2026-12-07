import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

let nextId = 4;

export default class Notifications extends Component {
  @tracked items = [1, 2, 3];

  add = () => (this.items = [...this.items, nextId++]);
  remove = (id: number) =>
    (this.items = this.items.filter((item) => item !== id));

  <template>
    <div class="stage-col" style="height: 300px; justify-content: flex-start">
      <button
        type="button"
        class="btn primary"
        {{on "click" this.add}}
      >Add</button>
      <ul class="list">
        <AnimatePresence @initial={{false}}>
          {{#each this.items key="@identity" as |id|}}
            <motion.li
              class="list-item"
              style="justify-content: space-between"
              @layout={{true}}
              @initial={{hash opacity=0 x=-40}}
              @animate={{hash opacity=1 x=0}}
              @exit={{hash opacity=0 x=60}}
            >
              Notification
              {{id}}
              <button
                type="button"
                class="btn"
                {{on "click" (fn this.remove id)}}
              >×</button>
            </motion.li>
          {{/each}}
        </AnimatePresence>
      </ul>
    </div>
  </template>
}

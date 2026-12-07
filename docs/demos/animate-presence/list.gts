import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

let nextId = 4;

export default class List extends Component {
  @tracked items = [1, 2, 3];

  add = () => (this.items = [...this.items, nextId++]);
  remove = (item: number) =>
    (this.items = this.items.filter((i) => i !== item));

  <template>
    <div class="stage-col" style="width: 260px">
      <button type="button" class="btn primary" {{on "click" this.add}}>Add item</button>
      <ul class="list" style="position: relative; width: 100%">
        <AnimatePresence @mode="popLayout">
          {{#each this.items key="@identity" as |item|}}
            <motion.li
              class="list-item"
              @layout={{true}}
              @initial={{hash opacity=0 x=-40}}
              @animate={{hash opacity=1 x=0}}
              @exit={{hash opacity=0 scale=0.8}}
              @transition={{hash type="spring" bounce=0.25 visualDuration=0.35}}
              {{on "click" (fn this.remove item)}}
            >
              Item
              {{item}}
              <small style="opacity: 0.6">(click to remove)</small>
            </motion.li>
          {{/each}}
        </AnimatePresence>
      </ul>
    </div>
  </template>
}

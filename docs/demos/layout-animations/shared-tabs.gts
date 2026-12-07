import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const tabs = ['Tomato', 'Lettuce', 'Cheese'];
const eq = (a: unknown, b: unknown) => a === b;

export default class SharedTabs extends Component {
  @tracked selected = 'Tomato';

  select = (tab: string) => (this.selected = tab);

  <template>
    <nav class="stage-row" style="--demo-gap: 4px">
      {{#each tabs as |tab|}}
        <button
          type="button"
          class="pill"
          style="position: relative; background: transparent; border: 0; box-shadow: none; cursor: pointer"
          {{on "click" (fn this.select tab)}}
        >
          {{tab}}
          {{#if (eq tab this.selected)}}
            <motion.div
              style="position: absolute; left: 8px; right: 8px; bottom: -2px; height: 3px; border-radius: 3px; background: var(--em-gradient)"
              @layoutId="underline"
              @transition={{hash type="spring" visualDuration=0.3 bounce=0.2}}
            />
          {{/if}}
        </button>
      {{/each}}
    </nav>
  </template>
}

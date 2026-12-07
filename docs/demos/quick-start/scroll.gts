import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef } from 'ember-motion';

const items = ['Amber', 'Ember', 'Flame', 'Spark', 'Glow'];

export default class ScrollDemo extends Component {
  scroller = createRef();

  <template>
    <div
      {{this.scroller}}
      style="height: 260px; width: 320px; overflow-y: auto; padding: 12px 0"
    >
      <p
        style="text-align: center; color: var(--vp-c-text-2); margin: 0 0 160px"
      >
        Scroll down ↓
      </p>
      <div class="stage-col">
        {{#each items as |label|}}
          <motion.div
            class="card"
            style="margin-bottom: 40px"
            @initial={{hash opacity=0 x=-80}}
            @whileInView={{hash opacity=1 x=0}}
            @viewport={{hash root=this.scroller amount=0.6}}
          >
            <h4>{{label}}</h4>
            <p>Animates in as it enters the scroll area.</p>
          </motion.div>
        {{/each}}
      </div>
    </div>
  </template>
}

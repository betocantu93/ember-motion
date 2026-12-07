import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef } from 'ember-motion';

const cards = ['Springs', 'Keyframes', 'Gestures', 'Layout', 'Scroll'];

export default class Reveal extends Component {
  scroller = createRef();

  <template>
    <div
      {{this.scroller}}
      style="height: 300px; width: 340px; overflow-y: auto; padding: 24px 0"
    >
      <div class="stage-col" style="--demo-gap: 32px">
        {{#each cards as |title|}}
          <motion.div
            class="card"
            @initial={{hash opacity=0 y=60 scale=0.9}}
            @whileInView={{hash opacity=1 y=0 scale=1}}
            @viewport={{hash root=this.scroller once=true amount=0.5}}
            @transition={{hash type="spring" visualDuration=0.5 bounce=0.3}}
          >
            <h4>{{title}}</h4>
            <p>Revealed once, the first time it scrolls into view.</p>
          </motion.div>
        {{/each}}
      </div>
    </div>
  </template>
}

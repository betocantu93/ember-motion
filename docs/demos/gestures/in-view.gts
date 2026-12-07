import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef } from 'ember-motion';

export default class InView extends Component {
  scroller = createRef();

  <template>
    <div
      {{this.scroller}}
      style="height: 260px; width: 320px; overflow-y: auto"
    >
      <p
        style="text-align: center; color: var(--vp-c-text-2); margin: 100px 0 320px"
      >
        Scroll down ↓
      </p>
      <div class="stage-col" style="padding-bottom: 80px">
        <motion.div
          class="box lg"
          @initial={{hash scale=0.4 rotate=-90 opacity=0}}
          @whileInView={{hash scale=1 rotate=0 opacity=1}}
          @viewport={{hash root=this.scroller amount=0.8}}
        />
      </div>
    </div>
  </template>
}

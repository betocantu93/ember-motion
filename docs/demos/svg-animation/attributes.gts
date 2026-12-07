import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Attributes extends Component {
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn);

  <template>
    <div class="stage-col">
      <svg width="320" height="160" viewBox="0 0 320 160">
        <motion.circle
          cy="80"
          fill="#ff5a1f"
          @initial={{false}}
          @animate={{hash cx=(if this.isOn 250 70) r=(if this.isOn 60 30)}}
          @transition={{hash type="spring" bounce=0.4}}
        />
        <motion.rect
          y="65"
          width="30"
          height="30"
          rx="6"
          fill="#ffb224"
          @initial={{false}}
          @animate={{hash
            attrX=(if this.isOn 20 270)
            rotate=(if this.isOn 0 180)
          }}
          @transition={{hash duration=0.8}}
        />
      </svg>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Toggle</button>
    </div>
  </template>
}

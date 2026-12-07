import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class PerValue extends Component {
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn);

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @animate={{hash x=(if this.isOn 100 -100) opacity=(if this.isOn 1 0.3)}}
        @transition={{hash
          type="spring"
          bounce=0.5
          opacity=(hash duration=1.2 ease="linear")
        }}
      />
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Toggle</button>
    </div>
  </template>
}

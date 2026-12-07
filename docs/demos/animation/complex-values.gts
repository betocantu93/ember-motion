import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class ComplexValues extends Component {
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn);

  <template>
    <div class="stage-col">
      <motion.div
        style="width: 120px; height: 120px"
        @initial={{false}}
        @animate={{if
          this.isOn
          (hash
            backgroundColor="#ff2e63"
            borderRadius="50%"
            boxShadow="0px 20px 40px -10px rgba(255, 46, 99, 0.8)"
            filter="hue-rotate(0deg) blur(0px)"
          )
          (hash
            backgroundColor="#ffb224"
            borderRadius="12px"
            boxShadow="0px 4px 8px -2px rgba(255, 178, 36, 0.5)"
            filter="hue-rotate(40deg) blur(0px)"
          )
        }}
        @transition={{hash duration=0.6}}
      />
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        Toggle
      </button>
    </div>
  </template>
}

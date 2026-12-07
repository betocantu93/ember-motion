import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { motion, MotionConfig } from 'ember-motion';

export default class ReducedMotion extends Component {
  @tracked reduce = false;
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn);
  toggleReduce = () => (this.reduce = !this.reduce);

  get mode(): 'always' | 'never' {
    return this.reduce ? 'always' : 'never';
  }

  <template>
    <MotionConfig @reducedMotion={{this.mode}}>
      <div class="stage-col">
        <motion.div
          class="box"
          @animate={{hash
            x=(if this.isOn 100 -100)
            rotate=(if this.isOn 180 0)
            opacity=(if this.isOn 1 0.5)
          }}
          @transition={{hash duration=0.8}}
        />
        <div class="stage-row" style="--demo-gap: 8px">
          <button
            type="button"
            class="btn primary"
            {{on "click" this.toggle}}
          >Animate</button>
          <button type="button" class="btn" {{on "click" this.toggleReduce}}>
            reducedMotion:
            {{this.mode}}
          </button>
        </div>
      </div>
    </MotionConfig>
  </template>
}

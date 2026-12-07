import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, MotionConfig } from 'ember-motion';

export default class ReducedConfig extends Component {
  @tracked isOpen = false;

  toggle = () => (this.isOpen = !this.isOpen);

  <template>
    <div
      class="stage-col"
      style="width: min(100%, 420px); align-items: stretch"
    >
      {{! In an app, use @reducedMotion="user" to follow the device setting. }}
      <MotionConfig @reducedMotion="never">
        <div style="display: flex; align-items: center; gap: 12px">
          <code style="width: 80px; font-size: 12px">"never"</code>
          <motion.div
            class="box sm"
            @animate={{hash
              x=(if this.isOpen 200 0)
              rotate=(if this.isOpen 180 0)
              opacity=(if this.isOpen 1 0.5)
            }}
            @transition={{hash duration=0.8}}
          />
        </div>
      </MotionConfig>
      <MotionConfig @reducedMotion="always">
        <div style="display: flex; align-items: center; gap: 12px">
          <code style="width: 80px; font-size: 12px">"always"</code>
          <motion.div
            class="box sm"
            @animate={{hash
              x=(if this.isOpen 200 0)
              rotate=(if this.isOpen 180 0)
              opacity=(if this.isOpen 1 0.5)
            }}
            @transition={{hash duration=0.8}}
          />
        </div>
      </MotionConfig>
      <button
        type="button"
        class="btn primary"
        style="align-self: center"
        {{on "click" this.toggle}}
      >Animate both</button>
    </div>
  </template>
}

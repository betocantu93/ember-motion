import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Callbacks extends Component {
  @tracked isOpen = false;
  @tracked status = 'Idle';

  toggle = () => (this.isOpen = !this.isOpen);
  started = () => (this.status = 'Animating…');
  completed = () => (this.status = 'Complete');

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @animate={{hash scaleX=(if this.isOpen 2.2 1)}}
        @transition={{hash duration=0.8}}
        @onAnimationStart={{this.started}}
        @onAnimationComplete={{this.completed}}
      />
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        Toggle
      </button>
      <span class="pill">{{this.status}}</span>
    </div>
  </template>
}

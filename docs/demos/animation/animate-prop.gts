import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class AnimateProp extends Component {
  @tracked x = 0;
  @tracked rotate = 0;

  shuffle = () => {
    this.x = Math.round(Math.random() * 240 - 120);
    this.rotate = Math.round(Math.random() * 360 - 180);
  };

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @animate={{hash x=this.x rotate=this.rotate}}
      />
      <button type="button" class="btn primary" {{on "click" this.shuffle}}>
        Move
      </button>
      <code>x: {{this.x}}, rotate: {{this.rotate}}</code>
    </div>
  </template>
}

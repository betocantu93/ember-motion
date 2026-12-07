import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Wildcard extends Component {
  @tracked x = -100;

  move = () => (this.x = this.x === -100 ? 100 : -100);

  <template>
    <div class="stage-col">
      {{! null means "wherever it is right now" }}
      <motion.div
        class="ball"
        @animate={{hash x=(array null 0 this.x) y=(array null -60 0)}}
        @transition={{hash duration=0.8}}
      />
      <button type="button" class="btn primary" {{on "click" this.move}}>
        Jump
      </button>
    </div>
  </template>
}

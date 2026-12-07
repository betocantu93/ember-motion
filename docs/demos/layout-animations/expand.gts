import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Expand extends Component {
  @tracked isOpen = false;

  toggle = () => (this.isOpen = !this.isOpen);

  <template>
    <motion.div
      class="card"
      style="cursor: pointer; overflow: hidden"
      @layout={{true}}
      @style={{hash borderRadius=16}}
      {{on "click" this.toggle}}
    >
      <motion.h4 @layout="position">Click to
        {{if this.isOpen "collapse" "expand"}}</motion.h4>
      {{#if this.isOpen}}
        <motion.p
          @initial={{hash opacity=0}}
          @animate={{hash opacity=1}}
          @transition={{hash delay=0.15}}
        >
          The card animates from its old size to its new one with a transform,
          so it stays smooth even though width and height changed. Its corners
          and the heading are scale-corrected along the way.
        </motion.p>
      {{/if}}
    </motion.div>
  </template>
}

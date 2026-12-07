import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

export default class TapEvents extends Component {
  @tracked log = 'Hover, press, or press and drag away to cancel';

  hoverStart = () => (this.log = 'onHoverStart');
  hoverEnd = () => (this.log = 'onHoverEnd');
  tapStart = () => (this.log = 'onTapStart');
  tap = () => (this.log = 'onTap');
  tapCancel = () => (this.log = 'onTapCancel');

  <template>
    <div class="stage-col">
      <motion.div
        class="box lg"
        @whileHover={{hash scale=1.05}}
        @whileTap={{hash scale=0.9}}
        @onHoverStart={{this.hoverStart}}
        @onHoverEnd={{this.hoverEnd}}
        @onTapStart={{this.tapStart}}
        @onTap={{this.tap}}
        @onTapCancel={{this.tapCancel}}
      />
      <code>{{this.log}}</code>
    </div>
  </template>
}

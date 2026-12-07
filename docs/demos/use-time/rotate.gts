import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useTime, useTransform } from 'ember-motion';

export default class Rotate extends Component {
  time = useTime(this);
  // One full turn every 4 seconds, forever: clamp: false keeps mapping past the range.
  rotate = useTransform(this.time, [0, 4000], [0, 360], { clamp: false });
  // A gentle pulse from the same clock.
  scale = useTransform(this.time, (t: number) => 1 + Math.sin(t / 400) * 0.08);

  <template>
    <motion.div
      class="box"
      @style={{hash rotate=this.rotate scale=this.scale}}
    />
  </template>
}

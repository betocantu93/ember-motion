import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useMotionValue, useTransform } from 'ember-motion';

export default class DragTransform extends Component {
  x = useMotionValue(0, this);
  background = useTransform(
    this.x,
    [-150, 0, 150],
    ['#7c3aed', '#ff5a1f', '#16a34a'],
  );
  rotate = useTransform(this.x, [-150, 150], [-30, 30]);
  // Outside the input range the output is clamped: past 150px, the label stays at 1.
  tickOpacity = useTransform(this.x, [60, 150], [0, 1]);
  crossOpacity = useTransform(this.x, [-60, -150], [0, 1]);

  <template>
    <motion.div
      style="width: min(100%, 420px); height: 200px; border-radius: 20px; display: grid; place-items: center"
      @style={{hash background=this.background}}
    >
      <motion.div
        class="box"
        style="background: #fff; color: #211a16; font-size: 28px"
        @drag="x"
        @dragSnapToOrigin={{true}}
        @style={{hash x=this.x rotate=this.rotate}}
      >
        <motion.span
          style="position: absolute"
          @style={{hash opacity=this.tickOpacity}}
        >✓</motion.span>
        <motion.span
          style="position: absolute"
          @style={{hash opacity=this.crossOpacity}}
        >✕</motion.span>
      </motion.div>
    </motion.div>
  </template>
}

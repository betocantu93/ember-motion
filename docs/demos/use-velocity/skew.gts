import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import {
  motion,
  useMotionValue,
  useVelocity,
  useTransform,
  useSpring,
} from 'ember-motion';

export default class Skew extends Component {
  x = useMotionValue(0, this);
  xVelocity = useVelocity(this.x, this);
  // Lean into the direction of travel, in proportion to speed.
  skewX = useSpring(
    useTransform(this.xVelocity, [-2000, 0, 2000], [30, 0, -30]),
    {
      stiffness: 400,
      damping: 30,
    },
  );

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @drag="x"
        @dragConstraints={{hash left=-160 right=160}}
        @style={{hash x=this.x skewX=this.skewX}}
      />
      <small style="opacity: 0.7">Fling the box sideways</small>
    </div>
  </template>
}

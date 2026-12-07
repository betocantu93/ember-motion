import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import {
  motion,
  useMotionValue,
  useTransform,
  useMotionTemplate,
} from 'ember-motion';

export default class Shadow extends Component {
  x = useMotionValue(0, this);
  y = useMotionValue(0, this);
  // The light source sits above the stage, so the shadow falls away from it.
  shadowX = useTransform(this.x, (v: number) => v / -6);
  shadowY = useTransform(this.y, (v: number) => 12 + v / -6);
  blur = useTransform(
    [this.x, this.y],
    ([x, y]: number[]) => 16 + Math.hypot(x!, y!) / 8,
  );
  filter = useMotionTemplate`drop-shadow(${this.shadowX}px ${this.shadowY}px ${this.blur}px rgba(255, 90, 31, 0.55))`;

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @drag={{true}}
        @dragSnapToOrigin={{true}}
        @style={{hash x=this.x y=this.y filter=this.filter boxShadow="none"}}
      />
      <small style="opacity: 0.7">Drag the box around</small>
    </div>
  </template>
}

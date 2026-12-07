import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, useMotionValue, useTransform } from 'ember-motion';

export default class Compose extends Component {
  x = useMotionValue(0, this);
  // One input, several outputs: none of them re-render the component.
  opacity = useTransform(this.x, [-150, 0, 150], [0.3, 1, 0.3]);
  rotate = useTransform(this.x, [-150, 150], [-45, 45]);
  scale = useTransform(this.x, [-150, 0, 150], [0.8, 1, 0.8]);

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @drag="x"
        @dragSnapToOrigin={{true}}
        @style={{hash
          x=this.x
          opacity=this.opacity
          rotate=this.rotate
          scale=this.scale
        }}
      />
      <small style="opacity: 0.7">Drag sideways and let go</small>
    </div>
  </template>
}

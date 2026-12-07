import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useScroll, useTransform } from 'ember-motion';

export default class Parallax extends Component {
  scroller = createRef();
  target = createRef();

  // Progress of `target` through the scroller: 0 as it enters, 1 as it leaves.
  scroll = useScroll(this, {
    container: this.scroller,
    target: this.target,
    offset: ['start end', 'end start'],
  });

  y = useTransform(this.scroll.scrollYProgress, [0, 1], [-80, 80]);
  rotate = useTransform(this.scroll.scrollYProgress, [0, 1], [-45, 45]);

  <template>
    <div
      {{this.scroller}}
      style="height: 280px; width: 340px; overflow-y: auto"
    >
      <div
        style="height: 260px; display: grid; place-items: center; color: var(--vp-c-text-2)"
      >
        Scroll down ↓
      </div>
      <div {{this.target}} class="stage-row" style="height: 240px">
        <div class="box ghost"></div>
        <motion.div class="box" @style={{hash y=this.y rotate=this.rotate}} />
        <div class="box ghost"></div>
      </div>
      <div style="height: 260px"></div>
    </div>
  </template>
}

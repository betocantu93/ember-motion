import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, MotionText, useScroll, useTransform } from 'ember-motion';

export default class PageProgress extends Component {
  // No container: track the page.
  scroll = useScroll(this);
  percent = useTransform(this.scroll.scrollYProgress, (v: number) =>
    Math.round(v * 100),
  );

  <template>
    <div class="stage-col" style="width: min(100%, 360px)">
      <div
        style="width: 100%; height: 10px; border-radius: 5px; background: rgba(255, 90, 31, 0.12); overflow: hidden"
      >
        <motion.div
          style="height: 100%; background: var(--em-gradient)"
          @style={{hash scaleX=this.scroll.scrollYProgress originX=0}}
        />
      </div>
      <span class="pill">Page scrolled:
        <MotionText @value={{this.percent}} />%</span>
      <small style="opacity: 0.7">Scroll this page to move the bar</small>
    </div>
  </template>
}

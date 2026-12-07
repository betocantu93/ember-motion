import Component from '@glimmer/component';
import { array, hash } from '@ember/helper';
import { motion, createRef, useScroll, useSpring } from 'ember-motion';

export default class ScrollProgress extends Component {
  scroller = createRef();
  scroll = useScroll(this, { container: this.scroller });
  scaleX = useSpring(this.scroll.scrollYProgress, {
    stiffness: 200,
    damping: 30,
    restDelta: 0.001,
  });

  <template>
    <div
      style="position: relative; width: 360px; border-radius: 14px; overflow: hidden; border: 1px solid var(--vp-c-divider); background: var(--demo-surface)"
    >
      <motion.div
        style="position: absolute; top: 0; left: 0; right: 0; height: 6px; z-index: 1; background: var(--em-gradient); transform-origin: 0%"
        @style={{hash scaleX=this.scaleX}}
      />
      <div
        {{this.scroller}}
        style="height: 260px; overflow-y: auto; padding: 20px 24px"
      >
        {{#each (array 1 2 3 4 5 6 7 8) as |n|}}
          <h4 style="margin: 12px 0 4px">Section {{n}}</h4>
          <p style="margin: 0; color: var(--vp-c-text-2); font-size: 13px">
            Scroll this panel. The bar above tracks how far through it you are,
            smoothed with a spring.
          </p>
        {{/each}}
      </div>
    </div>
  </template>
}

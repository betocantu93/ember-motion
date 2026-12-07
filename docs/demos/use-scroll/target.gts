import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useScroll, useTransform } from 'ember-motion';

export default class Target extends Component {
  container = createRef();
  target = createRef();

  // 0 when the target's top meets the container's bottom,
  // 1 when its bottom leaves the container's top.
  scroll = useScroll(this, {
    container: this.container,
    target: this.target,
    offset: ['start end', 'end start'],
  });
  scale = useTransform(this.scroll.scrollYProgress, [0, 0.5, 1], [0.4, 1, 0.4]);
  rotate = useTransform(this.scroll.scrollYProgress, [0, 1], [-90, 90]);
  opacity = useTransform(
    this.scroll.scrollYProgress,
    [0, 0.5, 1],
    [0.2, 1, 0.2],
  );

  <template>
    <div
      class="card"
      style="width: min(100%, 360px); height: 220px; overflow-y: auto; padding: 0"
      {{this.container}}
    >
      <div
        style="height: 130px; display: grid; place-items: center; opacity: 0.6"
      >Scroll down</div>
      <div style="display: grid; place-items: center; padding: 20px 0">
        <motion.div
          class="box"
          {{this.target}}
          @style={{hash
            scale=this.scale
            rotate=this.rotate
            opacity=this.opacity
          }}
        />
      </div>
      <div style="height: 240px"></div>
    </div>
  </template>
}

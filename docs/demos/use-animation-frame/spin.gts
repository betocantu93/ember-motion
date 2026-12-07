import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { createRef, useAnimationFrame } from 'ember-motion';

export default class Spin extends Component {
  cube = createRef();

  constructor(owner: Owner, args: object) {
    super(owner, args);
    useAnimationFrame(this, (time) => {
      const element = this.cube.current;
      if (!element) return;
      const rotate = Math.sin(time / 10000) * 200;
      const y = (1 + Math.sin(time / 1000)) * -30;
      element.style.transform = `translateY(${y}px) rotateX(${rotate}deg) rotateY(${rotate}deg)`;
    });
  }

  <template>
    <div style="perspective: 600px">
      <div class="box" style="transform-style: preserve-3d" {{this.cube}}></div>
    </div>
  </template>
}

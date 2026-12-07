import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useScroll, trackedValue } from 'ember-motion';

const chapters = Array.from({ length: 12 }, (_, i) => i + 1);

export default class Percent extends Component {
  container = createRef();
  scroll = useScroll(this, { container: this.container });
  // Bridge the motion value into tracked state, so getters can depend on it.
  progress = trackedValue(this, this.scroll.scrollYProgress);

  get isDone() {
    return this.progress.current > 0.98;
  }

  get label() {
    return this.isDone
      ? 'Done!'
      : `${Math.round(this.progress.current * 100)}% read`;
  }

  <template>
    <div class="stage-col" style="width: min(100%, 360px)">
      <span class="pill {{if this.isDone 'active'}}">{{this.label}}</span>
      <ul
        class="list card"
        style="width: 100%; height: 170px; overflow-y: auto; padding: 12px"
        {{this.container}}
      >
        {{#each chapters as |n|}}
          <motion.li class="list-item" @whileHover={{hash x=4}}>Chapter
            {{n}}</motion.li>
        {{/each}}
      </ul>
    </div>
  </template>
}

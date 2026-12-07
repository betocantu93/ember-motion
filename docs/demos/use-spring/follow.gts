import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, useMotionValue, useSpring } from 'ember-motion';

export default class Follow extends Component {
  x = useMotionValue(0, this);
  springX = useSpring(this.x, { stiffness: 120, damping: 12 });

  update = (event: Event) =>
    this.x.set(Number((event.target as HTMLInputElement).value));

  <template>
    <div class="stage-col" style="width: min(100%, 360px)">
      <div
        class="stage-col"
        style="gap: 12px; width: 100%; align-items: center"
      >
        <motion.div class="ball sm alt" @style={{hash x=this.x}} />
        <motion.div class="ball sm" @style={{hash x=this.springX}} />
      </div>
      <input
        type="range"
        min="-150"
        max="150"
        value="0"
        aria-label="x"
        style="width: 100%; accent-color: var(--em-ember)"
        {{on "input" this.update}}
      />
      <small style="opacity: 0.7">Top: the raw value. Bottom: useSpring
        following it.</small>
    </div>
  </template>
}

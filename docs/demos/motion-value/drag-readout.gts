import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  MotionText,
  animate,
  useMotionValue,
  useTransform,
} from 'ember-motion';

export default class DragReadout extends Component {
  // A motion value: changing it updates the box without re-rendering.
  x = useMotionValue(0, this);
  rounded = useTransform(this.x, (latest: number) => Math.round(latest));

  reset = () => animate(this.x, 0, { type: 'spring', bounce: 0.4 });
  jumpRight = () => this.x.jump(120);

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @drag="x"
        @dragConstraints={{hash left=-150 right=150}}
        @style={{hash x=this.x}}
      />
      <span class="pill">x = <MotionText @value={{this.rounded}} />px</span>
      <div class="stage-row">
        <button
          type="button"
          class="btn"
          {{on "click" this.jumpRight}}
        >jump(120)</button>
        <button
          type="button"
          class="btn primary"
          {{on "click" this.reset}}
        >Animate to 0</button>
      </div>
    </div>
  </template>
}

import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import {
  animate,
  MotionText,
  useMotionValue,
  useTransform,
} from 'ember-motion';

export default class Counter extends Component {
  count = useMotionValue(0, this);
  rounded = useTransform(this.count, (latest: number) => Math.round(latest));

  constructor(owner: unknown, args: object) {
    super(owner as never, args as never);
    this.run();
  }

  run = () => {
    this.count.set(0);
    animate(this.count, 100, { duration: 3, ease: 'easeOut' });
  };

  <template>
    <div class="stage-col">
      <div
        style="font-size: 72px; font-weight: 800; font-variant-numeric: tabular-nums; background: var(--em-gradient); -webkit-background-clip: text; background-clip: text; color: transparent"
      >
        <MotionText @value={{this.rounded}} />
      </div>
      <button type="button" class="btn primary" {{on "click" this.run}}>Count
        again</button>
    </div>
  </template>
}

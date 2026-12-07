import Component from '@glimmer/component';
import { MotionText, useTime, useTransform } from 'ember-motion';

export default class Clock extends Component {
  time = useTime(this);
  seconds = useTransform(this.time, (ms: number) => (ms / 1000).toFixed(2));

  <template>
    <div class="card" style="text-align: center">
      <h4>Mounted for</h4>
      <p
        style="font-size: 28px; font-weight: 700; font-variant-numeric: tabular-nums; color: var(--vp-c-text-1)"
      >
        <MotionText @value={{this.seconds}} />s
      </p>
    </div>
  </template>
}

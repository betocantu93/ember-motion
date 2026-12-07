import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  useMotionValue,
  useMotionValueEvent,
} from 'ember-motion';

export default class EventLog extends Component {
  @tracked status = 'idle';
  @tracked changes = 0;
  x = useMotionValue(0, this);

  constructor(owner: Owner, args: object) {
    super(owner, args);
    useMotionValueEvent(this, this.x, 'animationStart', () => {
      this.status = 'animating';
      this.changes = 0;
    });
    useMotionValueEvent(this, this.x, 'change', () => this.changes++);
    useMotionValueEvent(
      this,
      this.x,
      'animationComplete',
      () => (this.status = 'complete'),
    );
  }

  get isAnimating() {
    return this.status === 'animating';
  }

  toggle = () =>
    animate(this.x, this.x.get() > 0 ? -120 : 120, { duration: 0.8 });

  <template>
    <div class="stage-col">
      <motion.div class="box sm" @style={{hash x=this.x}} />
      <div class="stage-row">
        <span
          class="pill {{if this.isAnimating 'active'}}"
        >{{this.status}}</span>
        <span class="pill">{{this.changes}} change events</span>
      </div>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Animate x</button>
    </div>
  </template>
}

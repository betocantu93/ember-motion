import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion, useReducedMotion } from 'ember-motion';

export default class Status extends Component {
  @tracked isOpen = false;
  reducedMotion = useReducedMotion(this);

  // With reduced motion, fade instead of sliding across the screen.
  get target() {
    if (this.reducedMotion.current) return { opacity: this.isOpen ? 1 : 0.3 };
    return { x: this.isOpen ? 100 : -100, opacity: 1 };
  }

  toggle = () => (this.isOpen = !this.isOpen);

  <template>
    <div class="stage-col">
      <span class="pill {{if this.reducedMotion.current 'active'}}">
        Reduced motion:
        {{if this.reducedMotion.current "on" "off"}}
      </span>
      <motion.div class="box" @animate={{this.target}} />
      <button
        type="button"
        class="btn primary"
        {{on "click" this.toggle}}
      >Toggle</button>
    </div>
  </template>
}

import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { motion } from 'ember-motion';

export default class LayoutDemo extends Component {
  @tracked isOn = false;

  toggle = () => (this.isOn = !this.isOn);

  get trackStyle() {
    return htmlSafe(`display: flex; justify-content: ${this.isOn ? 'flex-end' : 'flex-start'};
      width: 140px; padding: 10px; border: 0; border-radius: 999px; cursor: pointer;
      background: ${this.isOn ? 'var(--em-ember)' : 'var(--vp-c-default-1)'};`);
  }

  <template>
    <button
      type="button"
      aria-pressed={{if this.isOn "true" "false"}}
      aria-label="Toggle"
      style={{this.trackStyle}}
      {{on "click" this.toggle}}
    >
      <motion.div
        class="ball"
        style="background: #fff"
        @layout={{true}}
        @transition={{hash type="spring" visualDuration=0.25 bounce=0.3}}
      />
    </button>
  </template>
}

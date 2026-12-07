import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class ViewBox extends Component {
  @tracked isZoomed = false;

  toggle = () => (this.isZoomed = !this.isZoomed);

  <template>
    <div class="stage-col">
      <motion.svg
        width="240"
        height="160"
        style="border: 1px solid var(--vp-c-divider); border-radius: 12px; background: var(--demo-surface)"
        @initial={{false}}
        @animate={{hash
          viewBox=(if this.isZoomed "100 50 100 66" "0 0 300 200")
        }}
        @transition={{hash duration=0.8 ease="easeInOut"}}
      >
        <circle cx="80" cy="100" r="40" fill="#ffb224" />
        <circle cx="150" cy="80" r="22" fill="#ff5a1f" />
        <rect x="200" y="70" width="60" height="60" rx="10" fill="#ff2e63" />
      </motion.svg>
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        {{if this.isZoomed "Zoom out" "Zoom in"}}
      </button>
    </div>
  </template>
}

import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const draw = {
  hidden: { pathLength: 0, opacity: 0 },
  visible: (i: number) => ({
    pathLength: 1,
    opacity: 1,
    transition: {
      pathLength: { delay: i * 0.4, type: 'spring', duration: 1.2, bounce: 0 },
      opacity: { delay: i * 0.4, duration: 0.01 },
    },
  }),
};

export default class PathDrawing extends Component {
  @tracked isVisible = true;

  toggle = () => (this.isVisible = !this.isVisible);

  <template>
    <div class="stage-col">
      <motion.svg
        width="300"
        height="140"
        viewBox="0 0 300 140"
        fill="none"
        stroke-width="10"
        stroke-linecap="round"
        @initial="hidden"
        @animate={{if this.isVisible "visible" "hidden"}}
      >
        <motion.circle
          cx="60"
          cy="70"
          r="50"
          stroke="#ff5a1f"
          @variants={{draw}}
          @custom={{0}}
        />
        <motion.line
          x1="130"
          y1="20"
          x2="190"
          y2="120"
          stroke="#ffb224"
          @variants={{draw}}
          @custom={{1}}
        />
        <motion.line
          x1="190"
          y1="20"
          x2="130"
          y2="120"
          stroke="#ffb224"
          @variants={{draw}}
          @custom={{1.5}}
        />
        <motion.rect
          x="215"
          y="20"
          width="75"
          height="100"
          rx="14"
          stroke="#ff2e63"
          @variants={{draw}}
          @custom={{2.5}}
        />
      </motion.svg>
      <button type="button" class="btn primary" {{on "click" this.toggle}}>
        {{if this.isVisible "Erase" "Draw"}}
      </button>
    </div>
  </template>
}

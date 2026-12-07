// Every stroke animates pathLength from 0 to 1, so the illustration draws
// itself. The variant is dynamic: @custom gives each stroke its place in the
// queue, and the fills fade in once the outlines are down.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

// pathSpacing: 2 leaves a gap after the dash that is longer than the path, so
// the round cap of the "next" dash can't peek in at the far end.
const draw = {
  hidden: { pathLength: 0, pathSpacing: 2, opacity: 0 },
  visible: (order: number) => ({
    pathLength: 1,
    opacity: 1,
    transition: {
      pathLength: { delay: order * 0.28, duration: 1.1, ease: 'easeInOut' },
      opacity: { delay: order * 0.28, duration: 0.01 },
    },
  }),
};

const fill = {
  hidden: { opacity: 0, scale: 0.9 },
  visible: (order: number) => ({
    opacity: 1,
    scale: 1,
    transition: { delay: order * 0.28 + 0.5, type: 'spring', bounce: 0.4 },
  }),
};

export default class LineDrawing extends Component {
  @tracked run = 0;

  // Rendering the drawing under a new key mounts it again, replaying @initial.
  replay = () => this.run++;

  <template>
    <div class="ex-drawing">
      {{#each (array this.run) key="@identity"}}
        <motion.svg
          viewBox="0 0 320 240"
          role="img"
          aria-label="A campfire under the stars"
          @initial="hidden"
          @animate="visible"
        >
          <defs>
            <linearGradient id="ex-drawing-fire" x1="0" y1="1" x2="0" y2="0">
              <stop offset="0" stop-color="#ff2e63" />
              <stop offset="0.55" stop-color="#ff5a1f" />
              <stop offset="1" stop-color="#ffb224" />
            </linearGradient>
          </defs>
          {{! fills }}
          <motion.path
            class="fill"
            fill="url(#ex-drawing-fire)"
            @variants={{fill}}
            @custom={{3}}
            d="M160 40C172 72 206 88 206 130C206 160 186 180 160 180C134 180 114 160 114 130C114 110 124 98 132 86C136 98 142 104 148 106C144 82 150 58 160 40Z"
          />
          <motion.path
            class="fill"
            fill="#ffe08a"
            @variants={{fill}}
            @custom={{4}}
            d="M160 108C168 124 180 134 180 152C180 166 171 176 160 176C149 176 140 166 140 152C140 134 152 124 160 108Z"
          />
          {{! strokes, in drawing order }}
          <motion.path
            class="line ground"
            @variants={{draw}}
            @custom={{0}}
            d="M36 206C90 196 130 212 176 204C222 196 250 210 286 202"
          />
          <motion.path
            class="line"
            @variants={{draw}}
            @custom={{1}}
            d="M96 196L224 164"
          />
          <motion.path
            class="line"
            @variants={{draw}}
            @custom={{1.4}}
            d="M224 196L96 164"
          />
          <motion.path
            class="line"
            @variants={{draw}}
            @custom={{2}}
            d="M160 40C172 72 206 88 206 130C206 160 186 180 160 180C134 180 114 160 114 130C114 110 124 98 132 86C136 98 142 104 148 106C144 82 150 58 160 40Z"
          />
          <motion.path
            class="line thin"
            @variants={{draw}}
            @custom={{3}}
            d="M160 108C168 124 180 134 180 152C180 166 171 176 160 176C149 176 140 166 140 152C140 134 152 124 160 108Z"
          />
          <motion.path
            class="line thin spark"
            @variants={{draw}}
            @custom={{4.2}}
            d="M232 84C226 70 238 62 232 46"
          />
          <motion.path
            class="line thin spark"
            @variants={{draw}}
            @custom={{4.5}}
            d="M88 100C94 88 82 78 90 62"
          />
          <motion.path
            class="line thin star"
            @variants={{draw}}
            @custom={{5}}
            d="M62 30V46M54 38H70M268 22V34M262 28H274M252 124V134M247 129H257"
          />
        </motion.svg>
      {{/each}}
      <button type="button" class="btn" {{on "click" this.replay}}>Draw again</button>
    </div>
    <style>
      .ex-drawing {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 8px;
        width: 100%;
      }
      .ex-drawing svg {
        width: min(100%, 380px);
        overflow: visible;
      }
      .ex-drawing .line {
        fill: none;
        stroke: var(--vp-c-text-1);
        stroke-width: 5;
        stroke-linecap: round;
        stroke-linejoin: round;
      }
      .ex-drawing .thin {
        stroke-width: 3;
      }
      .ex-drawing .ground {
        stroke: var(--vp-c-text-3);
      }
      .ex-drawing .spark {
        stroke: #ff5a1f;
      }
      .ex-drawing .star {
        stroke: #ffb224;
      }
      .ex-drawing .fill {
        transform-box: fill-box;
        transform-origin: 50% 100%;
      }
    </style>
  </template>
}

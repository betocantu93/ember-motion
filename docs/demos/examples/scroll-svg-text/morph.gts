// Motion can tween between two path strings when they have the same commands.
// So every shape here is traced with the same 96 points, clockwise from the
// top, and morphing is just animating `d` (with a spring, so it overshoots).
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, wrap } from 'ember-motion';

const POINTS = 96;
type Point = [x: number, y: number];

/** Trace a closed shape from a function of the angle around it, `t` (0 to 2π). */
function trace(point: (t: number) => Point) {
  const points = Array.from({ length: POINTS }, (_, i) => {
    const [x, y] = point((i / POINTS) * Math.PI * 2);
    return `${(100 + x).toFixed(1)} ${(100 + y).toFixed(1)}`;
  });
  return `M${points.join('L')}Z`;
}

/** A shape whose radius depends on the angle. */
const polar = (radius: (t: number) => number) =>
  trace((t) => [Math.sin(t) * radius(t), -Math.cos(t) * radius(t)]);

const shapes = [
  { name: 'Circle', color: '#ffb224', d: polar(() => 70) },
  {
    name: 'Flower',
    color: '#ff7a1a',
    d: polar((t) => 58 + 18 * Math.cos(6 * t)),
  },
  {
    name: 'Star',
    color: '#ff5a1f',
    d: polar((t) => 50 + 30 * Math.abs(Math.cos(2.5 * t)) ** 3),
  },
  {
    name: 'Heart',
    color: '#ff2e63',
    d: trace((t) => [
      4.6 * 16 * Math.sin(t) ** 3,
      -4.6 *
        (13 * Math.cos(t) -
          5 * Math.cos(2 * t) -
          2 * Math.cos(3 * t) -
          Math.cos(4 * t)) -
        8,
    ]),
  },
  {
    name: 'Squircle',
    color: '#d81b72',
    d: polar((t) => 62 / (Math.cos(t) ** 8 + Math.sin(t) ** 8) ** (1 / 8)),
  },
  {
    name: 'Blob',
    color: '#8b5cf6',
    d: polar((t) => 62 + 9 * Math.sin(3 * t + 1) + 7 * Math.cos(2 * t)),
  },
];

export default class Morph extends Component {
  @tracked index = 0;

  @tracked turns = 0;

  get shape() {
    return shapes[this.index]!;
  }

  // One full turn with every change.
  get spin() {
    return this.turns * 360;
  }

  select = (index: number) => {
    this.index = index;
    this.turns++;
  };
  next = () => this.select(wrap(0, shapes.length, this.index + 1));
  isSelected = (index: number) => index === this.index;

  <template>
    <div class="ex-morph">
      <motion.button
        type="button"
        class="shape"
        aria-label="Next shape"
        @whileHover={{hash scale=1.06}}
        @whileTap={{hash scale=0.9}}
        {{on "click" this.next}}
      >
        <motion.svg
          viewBox="0 0 200 200"
          aria-hidden="true"
          @animate={{hash rotate=this.spin}}
          @transition={{hash type="spring" stiffness=60 damping=14}}
        >
          <motion.path
            @initial={{false}}
            @animate={{hash d=this.shape.d fill=this.shape.color}}
            @transition={{hash
              d=(hash type="spring" stiffness=170 damping=11)
              fill=(hash duration=0.4)
            }}
          />
        </motion.svg>
      </motion.button>
      <div class="names">
        {{#each shapes as |shape index|}}
          <button
            type="button"
            class="pill {{if (this.isSelected index) 'active'}}"
            {{on "click" (fn this.select index)}}
          >{{shape.name}}</button>
        {{/each}}
      </div>
    </div>
    <style>
      .ex-morph {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 18px;
      }
      .ex-morph .shape {
        width: 220px;
        height: 220px;
        padding: 0;
        border: 0;
        background: none;
        cursor: pointer;
      }
      .ex-morph .shape:focus-visible {
        outline: 2px solid var(--vp-c-brand-1);
        border-radius: 24px;
      }
      /* The svg turns, so its corners would cover the pills: let clicks through. */
      .ex-morph svg {
        width: 100%;
        height: 100%;
        overflow: visible;
        pointer-events: none;
      }
      .ex-morph path {
        filter: drop-shadow(0 14px 18px rgba(255, 90, 31, 0.35));
      }
      .ex-morph .names {
        display: flex;
        flex-wrap: wrap;
        justify-content: center;
        gap: 8px;
      }
      .ex-morph .pill {
        cursor: pointer;
        height: 30px;
        padding: 0 13px;
        font: inherit;
        font-size: 12.5px;
        font-weight: 600;
      }
    </style>
  </template>
}

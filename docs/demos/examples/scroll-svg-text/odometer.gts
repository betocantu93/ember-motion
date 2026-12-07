// Each digit is a column of 0-9 inside a one-digit-tall window. Showing a digit
// means springing the column to y = -digit * 10%, so digits roll like a
// mechanical counter. The ring's pathLength and label animate from one motion value.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  MotionText,
  animate,
  useMotionValue,
  useSpring,
  useTransform,
} from 'ember-motion';

const GOAL = 10_000;
const numerals = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
const formatter = new Intl.NumberFormat('en-US', { minimumIntegerDigits: 4 });

class Digit extends Component<{ Args: { digit: string; place: number } }> {
  get y() {
    return `${Number(this.args.digit) * -10}%`;
  }

  // Lower places are lighter, so they settle first, like real number wheels.
  get spring() {
    return {
      type: 'spring',
      stiffness: 90,
      damping: 15,
      mass: 1 + this.args.place * 0.35,
    };
  }

  <template>
    <span class="digit">
      <motion.span
        class="wheel"
        @initial={{false}}
        @animate={{hash y=this.y}}
        @transition={{this.spring}}
      >
        {{#each numerals as |n|}}<span>{{n}}</span>{{/each}}
      </motion.span>
    </span>
  </template>
}

export default class Odometer extends Component {
  @tracked steps = 4_827;
  progress = useMotionValue(this.steps / GOAL, this);
  ring = useSpring(this.progress, { stiffness: 60, damping: 14 });
  percent = useTransform(this.ring, (p: number) => Math.round(p * 100));

  // "4,827" becomes characters, each tagged with its place counted from the right.
  get characters() {
    const characters = [...formatter.format(this.steps)];
    return characters.map((value, i) => ({
      value,
      place: characters.length - i,
      isDigit: value !== ',',
    }));
  }

  add = (amount: number) => {
    this.steps = Math.min(GOAL, this.steps + amount);
    this.progress.set(this.steps / GOAL);
  };

  reset = () => {
    this.steps = 0;
    animate(this.progress, 0, { duration: 0.2 });
  };

  <template>
    <div class="ex-odometer">
      <div class="ring">
        <svg viewBox="0 0 120 120" aria-hidden="true">
          <circle cx="60" cy="60" r="52" class="rail" />
          <motion.circle
            cx="60"
            cy="60"
            r="52"
            class="value"
            @style={{hash pathLength=this.ring}}
          />
        </svg>
        <strong><MotionText @value={{this.percent}} /><small>%</small></strong>
      </div>
      <div class="readout">
        <small>Steps today</small>
        <div class="number" role="status" aria-label="{{this.steps}} steps">
          {{#each this.characters key="place" as |character|}}
            {{#if character.isDigit}}
              <Digit @digit={{character.value}} @place={{character.place}} />
            {{else}}
              <span class="comma">,</span>
            {{/if}}
          {{/each}}
        </div>
        <div class="actions">
          <button
            type="button"
            class="btn primary"
            {{on "click" (fn this.add 1)}}
          >+1</button>
          <button
            type="button"
            class="btn"
            {{on "click" (fn this.add 349)}}
          >+349</button>
          <button
            type="button"
            class="btn"
            {{on "click" (fn this.add 2500)}}
          >+2,500</button>
          <button
            type="button"
            class="btn"
            {{on "click" this.reset}}
          >Reset</button>
        </div>
      </div>
    </div>
    <style>
      .ex-odometer {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        justify-content: center;
        gap: 28px;
      }
      .ex-odometer .ring {
        position: relative;
        width: 150px;
        height: 150px;
        display: grid;
        place-items: center;
      }
      .ex-odometer svg {
        position: absolute;
        inset: 0;
        transform: rotate(-90deg);
        overflow: visible;
      }
      .ex-odometer circle {
        fill: none;
        stroke-width: 11;
        stroke-linecap: round;
      }
      .ex-odometer .rail {
        stroke: var(--vp-c-default-soft, rgba(120, 96, 78, 0.12));
      }
      .ex-odometer .value {
        stroke: #ff5a1f;
        filter: drop-shadow(0 4px 8px rgba(255, 90, 31, 0.5));
      }
      .ex-odometer strong {
        font-size: 34px;
        font-weight: 800;
        letter-spacing: -0.04em;
        font-variant-numeric: tabular-nums;
        color: var(--vp-c-text-1);
      }
      .ex-odometer strong small {
        font-size: 16px;
        opacity: 0.5;
        margin-left: 2px;
      }
      .ex-odometer .readout {
        display: flex;
        flex-direction: column;
        gap: 8px;
      }
      .ex-odometer .readout > small {
        font-size: 12px;
        font-weight: 700;
        letter-spacing: 0.08em;
        text-transform: uppercase;
        color: var(--vp-c-text-2);
      }
      .ex-odometer .number {
        display: flex;
        font-size: 64px;
        line-height: 1;
        font-weight: 850;
        letter-spacing: -0.03em;
        font-variant-numeric: tabular-nums;
        color: var(--vp-c-text-1);
      }
      .ex-odometer .digit {
        height: 1em;
        overflow: hidden;
        mask-image: linear-gradient(
          transparent,
          #000 18%,
          #000 82%,
          transparent
        );
      }
      .ex-odometer .wheel {
        display: flex;
        flex-direction: column;
      }
      .ex-odometer .wheel span {
        height: 1em;
      }
      .ex-odometer .comma {
        opacity: 0.35;
      }
      .ex-odometer .actions {
        display: flex;
        flex-wrap: wrap;
        gap: 6px;
        margin-top: 4px;
      }
    </style>
  </template>
}

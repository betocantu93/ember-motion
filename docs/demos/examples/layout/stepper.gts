// `AnimatePresence @mode="wait"` swaps one step for the next, and `@custom`
// tells both the leaving and the entering step which way to slide. The active
// ring is one shared `@layoutId`, and the final tick draws itself.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

const steps = ['Plan', 'Team', 'Extras', 'Done'];
const plans = [
  { id: 'spark', name: 'Spark', price: 'Free' },
  { id: 'blaze', name: 'Blaze', price: '$12' },
  { id: 'inferno', name: 'Inferno', price: '$40' },
];
const sizes = ['Just me', '2 to 10', '11 to 50', '50+'];
const extras = ['Priority support', 'Audit log', 'Custom domain'];

const slide = {
  enter: (direction: number) => ({ x: direction * 60, opacity: 0 }),
  center: { x: 0, opacity: 1 },
  exit: (direction: number) => ({ x: direction * -60, opacity: 0 }),
};
const spring = { type: 'spring', visualDuration: 0.3, bounce: 0.2 };

export default class Stepper extends Component {
  @tracked step = 0;
  @tracked direction = 1;
  @tracked plan = 'Blaze';
  @tracked size = '2 to 10';
  @tracked chosen: string[] = ['Audit log'];

  get isFirst() {
    return this.step === 0;
  }
  get isLast() {
    return this.step === steps.length - 1;
  }
  get progress() {
    return this.step / (steps.length - 1);
  }

  go = (delta: number) => {
    this.direction = delta;
    this.step = this.isLast && delta > 0 ? 0 : this.step + delta;
  };

  is = (step: number) => step === this.step;
  isDone = (step: number) => step < this.step;
  has = (extra: string) => this.chosen.includes(extra);
  eq = (a: unknown, b: unknown) => a === b;
  pickPlan = (name: string) => (this.plan = name);
  pickSize = (size: string) => (this.size = size);
  toggleExtra = (extra: string) =>
    (this.chosen = this.has(extra)
      ? this.chosen.filter((e) => e !== extra)
      : [...this.chosen, extra]);

  <template>
    <div class="ex-stepper">
      <ol class="track">
        <motion.i
          class="fill"
          @initial={{false}}
          @animate={{hash scaleX=this.progress}}
          @transition={{spring}}
        />
        {{#each steps as |label index|}}
          <li
            class="{{if (this.is index) 'current'}}
              {{if (this.isDone index) 'done'}}"
          >
            <span class="node">
              {{#if (this.is index)}}
                <motion.i
                  class="ring"
                  @layoutId="step-ring"
                  @style={{hash borderRadius=999}}
                  @transition={{spring}}
                />
              {{/if}}
              <b>{{if (this.isDone index) "✓" (inc index)}}</b>
            </span>
            {{label}}
          </li>
        {{/each}}
      </ol>

      <div class="window">
        <AnimatePresence
          @mode="wait"
          @custom={{this.direction}}
          @initial={{false}}
        >
          {{#each (array this.step) key="@identity" as |step|}}
            <motion.div
              class="step"
              @custom={{this.direction}}
              @variants={{slide}}
              @initial="enter"
              @animate="center"
              @exit="exit"
              @transition={{hash duration=0.18 ease="easeOut"}}
            >
              {{#if (this.eq step 0)}}
                <h4>Pick a plan</h4>
                <div class="options">
                  {{#each plans key="id" as |plan|}}
                    <button
                      type="button"
                      class="option {{if (this.eq plan.name this.plan) 'on'}}"
                      {{on "click" (fn this.pickPlan plan.name)}}
                    >
                      {{#if (this.eq plan.name this.plan)}}
                        <motion.i
                          class="glow"
                          @layoutId="plan-glow"
                          @style={{hash borderRadius=14}}
                          @transition={{spring}}
                        />
                      {{/if}}
                      <span>{{plan.name}}</span><strong>{{plan.price}}</strong>
                    </button>
                  {{/each}}
                </div>
              {{else if (this.eq step 1)}}
                <h4>How big is your team?</h4>
                <div class="options">
                  {{#each sizes as |size|}}
                    <button
                      type="button"
                      class="option {{if (this.eq size this.size) 'on'}}"
                      {{on "click" (fn this.pickSize size)}}
                    >
                      {{#if (this.eq size this.size)}}
                        <motion.i
                          class="glow"
                          @layoutId="size-glow"
                          @style={{hash borderRadius=14}}
                          @transition={{spring}}
                        />
                      {{/if}}
                      <span>{{size}}</span>
                    </button>
                  {{/each}}
                </div>
              {{else if (this.eq step 2)}}
                <h4>Any extras?</h4>
                {{#each extras as |extra|}}
                  <button
                    type="button"
                    class="switch"
                    role="switch"
                    aria-checked={{if (this.has extra) "true" "false"}}
                    {{on "click" (fn this.toggleExtra extra)}}
                  >
                    {{extra}}
                    <span class="rail"><motion.i
                        @layout={{true}}
                        @transition={{spring}}
                      /></span>
                  </button>
                {{/each}}
              {{else}}
                <div class="finish">
                  <motion.svg
                    viewBox="0 0 48 48"
                    @initial={{hash scale=0.4}}
                    @animate={{hash scale=1}}
                    @transition={{hash type="spring" bounce=0.5}}
                  >
                    <circle cx="24" cy="24" r="22" />
                    <motion.path
                      d="M14 25l7 7 14-15"
                      @initial={{hash pathLength=0}}
                      @animate={{hash pathLength=1}}
                      @transition={{hash delay=0.2 duration=0.4}}
                    />
                  </motion.svg>
                  <h4>You’re all set</h4>
                  <p>{{this.plan}}
                    plan ·
                    {{this.size}}
                    ·
                    {{this.chosen.length}}
                    extras</p>
                </div>
              {{/if}}
            </motion.div>
          {{/each}}
        </AnimatePresence>
      </div>

      <div class="actions">
        <button
          type="button"
          class="btn"
          disabled={{this.isFirst}}
          {{on "click" (fn this.go -1)}}
        >Back</button>
        <button type="button" class="btn primary" {{on "click" (fn this.go 1)}}>
          {{if this.isLast "Start over" "Continue"}}
        </button>
      </div>

      <style>
        .ex-stepper {
          box-sizing: border-box;
          width: min(100%, 440px);
          padding: 22px;
          border-radius: 22px;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: var(--em-shadow);
          display: flex;
          flex-direction: column;
          gap: 18px;
        }
        .ex-stepper .track {
          list-style: none;
          margin: 0;
          padding: 0;
          position: relative;
          display: flex;
          justify-content: space-between;
        }
        .ex-stepper .track::before,
        .ex-stepper .fill {
          content: "";
          position: absolute;
          left: 14px;
          right: 14px;
          top: 13px;
          height: 3px;
          border-radius: 3px;
          background: var(--vp-c-default-soft);
        }
        .ex-stepper .fill {
          background: var(--em-gradient);
          transform-origin: left;
        }
        .ex-stepper .track li {
          margin: 0;
          position: relative;
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 4px;
          font-size: 11.5px;
          font-weight: 600;
          color: var(--vp-c-text-3);
          transition: color 0.3s;
        }
        .ex-stepper .track li.current,
        .ex-stepper .track li.done {
          color: var(--vp-c-text-1);
        }
        .ex-stepper .node {
          position: relative;
          width: 28px;
          height: 28px;
          display: grid;
          place-items: center;
          border-radius: 50%;
          background: var(--demo-surface);
          box-shadow: 0 0 0 2px var(--vp-c-default-soft) inset;
          transition:
            background-color 0.3s,
            color 0.3s;
        }
        .ex-stepper .done .node {
          background: var(--em-ember);
          color: #fff;
          box-shadow: none;
        }
        .ex-stepper .node b {
          position: relative;
          font-size: 12px;
        }
        .ex-stepper .ring {
          position: absolute;
          inset: -4px;
          border: 2px solid var(--em-ember);
          background: var(--vp-c-brand-soft);
        }
        .ex-stepper .window {
          height: 170px;
          overflow: hidden;
          margin: 0 -22px;
        }
        .ex-stepper .step {
          height: 100%;
          padding: 0 22px;
          display: flex;
          flex-direction: column;
          gap: 8px;
        }
        .ex-stepper h4 {
          margin: 0 0 4px;
          padding: 0;
          border: 0;
          font-size: 16px;
          font-weight: 680;
          letter-spacing: -0.01em;
        }
        .ex-stepper .options {
          display: flex;
          gap: 8px;
        }
        .ex-stepper .option {
          position: relative;
          flex: 1;
          height: 84px;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
          gap: 2px;
          border-radius: 14px;
          border: 1px solid var(--vp-c-divider);
          background: none;
          font: 600 13px/1.3 var(--vp-font-family-base);
          color: var(--vp-c-text-2);
          cursor: pointer;
          transition: color 0.2s;
        }
        .ex-stepper .option.on {
          color: var(--vp-c-text-1);
        }
        .ex-stepper .option > :not(.glow) {
          position: relative;
        }
        .ex-stepper .option strong {
          font-size: 20px;
          letter-spacing: -0.02em;
        }
        .ex-stepper .glow {
          position: absolute;
          inset: -1px;
          border: 2px solid var(--em-ember);
          background: var(--vp-c-brand-soft);
        }
        .ex-stepper .switch {
          display: flex;
          align-items: center;
          justify-content: space-between;
          height: 36px;
          padding: 0 4px;
          border: 0;
          background: none;
          font: 550 13.5px/1 var(--vp-font-family-base);
          color: var(--vp-c-text-1);
          cursor: pointer;
        }
        .ex-stepper .rail {
          display: flex;
          width: 40px;
          padding: 3px;
          border-radius: 999px;
          background: var(--vp-c-default-2);
          transition: background-color 0.25s;
        }
        .ex-stepper [aria-checked="true"] .rail {
          justify-content: flex-end;
          background: var(--em-ember);
        }
        .ex-stepper .rail i {
          width: 18px;
          height: 18px;
          border-radius: 50%;
          background: #fff;
          box-shadow: 0 1px 3px rgba(0, 0, 0, 0.25);
        }
        .ex-stepper .finish {
          height: 100%;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
          text-align: center;
        }
        .ex-stepper .finish svg {
          width: 52px;
          height: 52px;
          margin-bottom: 10px;
          fill: none;
          stroke-width: 4;
          stroke-linecap: round;
          stroke-linejoin: round;
        }
        .ex-stepper .finish circle {
          fill: var(--em-ember);
        }
        .ex-stepper .finish path {
          stroke: #fff;
        }
        .ex-stepper .finish p {
          margin: 0;
          font-size: 13px;
          color: var(--vp-c-text-2);
        }
        .ex-stepper .actions {
          display: flex;
          justify-content: space-between;
        }
        .ex-stepper :is(.option, .switch):focus-visible {
          outline: 2px solid var(--vp-c-brand-1);
          outline-offset: 2px;
        }
      </style>
    </div>
  </template>
}

const inc = (index: number) => index + 1;

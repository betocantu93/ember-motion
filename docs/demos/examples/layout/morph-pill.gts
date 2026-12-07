// One pill, four shapes. The pill has `@layout`, so when its content changes
// size it springs to the new shape instead of snapping. `popLayout` takes the
// old content out of the flow, and the two cross-fade inside.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  AnimatePresence,
  MotionText,
  useTime,
  useTransform,
} from 'ember-motion';

const modes = ['idle', 'timer', 'music', 'search'] as const;
type Mode = (typeof modes)[number];

const TIMER = 60_000;
const spring = { type: 'spring', visualDuration: 0.45, bounce: 0.3 };
const beat = (index: number) => ({
  duration: 0.7 + index * 0.13,
  repeat: Infinity,
  ease: 'easeInOut',
});

export default class MorphPill extends Component {
  @tracked mode: Mode = 'music';

  // The countdown runs on motion values, so it never re-renders the component.
  time = useTime(this);
  remaining = useTransform(this.time, (ms: number) => 1 - (ms % TIMER) / TIMER);
  clock = useTransform(this.remaining, (left: number) => {
    const seconds = Math.ceil((left * TIMER) / 1000);
    return `0:${String(seconds % 60).padStart(2, '0')}`;
  });

  is = (mode: Mode) => mode === this.mode;
  show = (mode: Mode) => (this.mode = mode);

  <template>
    <div class="ex-morph-pill">
      <div class="dock">
        <motion.div
          class="island"
          @layout={{true}}
          @style={{hash borderRadius=26}}
          @transition={{spring}}
        >
          <AnimatePresence @mode="popLayout" @initial={{false}}>
            {{#each (array this.mode) key="@identity" as |mode|}}
              <motion.div
                class="view {{mode}}"
                @layout="position"
                @initial={{hash opacity=0 scale=0.8 filter="blur(8px)"}}
                @animate={{hash opacity=1 scale=1 filter="blur(0px)"}}
                @exit={{hash
                  opacity=0
                  scale=0.8
                  filter="blur(8px)"
                  transition=(hash duration=0.15)
                }}
                @transition={{spring}}
              >
                {{#if (this.is "idle")}}
                  <i class="status" />
                  All quiet
                {{else if (this.is "timer")}}
                  <svg class="ring" viewBox="0 0 36 36" aria-hidden="true">
                    <circle cx="18" cy="18" r="15" />
                    <motion.circle
                      cx="18"
                      cy="18"
                      r="15"
                      class="arc"
                      @style={{hash pathLength=this.remaining}}
                    />
                  </svg>
                  <span class="label">Tea is steeping</span>
                  <span class="clock"><MotionText
                      @value={{this.clock}}
                    /></span>
                {{else if (this.is "music")}}
                  <i class="cover" />
                  <span class="track"><b>Low Tide</b><small>The Night Shift</small></span>
                  <span class="bars" aria-hidden="true">
                    {{#each (array 0 1 2 3) as |index|}}
                      <motion.i
                        @animate={{hash scaleY=(array 0.3 1 0.5 0.9 0.3)}}
                        @transition={{beat index}}
                      />
                    {{/each}}
                  </span>
                {{else}}
                  <svg
                    class="lens"
                    viewBox="0 0 20 20"
                    aria-hidden="true"
                  ><circle cx="9" cy="9" r="5.5" /><path
                      d="M13.5 13.5 17 17"
                    /></svg>
                  <input
                    type="text"
                    placeholder="Ask anything…"
                    aria-label="Search"
                  />
                  <kbd>↵</kbd>
                {{/if}}
              </motion.div>
            {{/each}}
          </AnimatePresence>
        </motion.div>
      </div>

      <div class="modes">
        {{#each modes as |mode|}}
          <button
            type="button"
            class="pill {{if (this.is mode) 'active'}}"
            {{on "click" (fn this.show mode)}}
          >{{mode}}</button>
        {{/each}}
      </div>

      <style>
        .ex-morph-pill {
          width: 100%;
          height: 250px;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: space-between;
        }
        .ex-morph-pill .dock {
          height: 150px;
          display: flex;
          align-items: flex-start;
          padding-top: 24px;
        }
        .ex-morph-pill .island {
          position: relative;
          background: #17120f;
          color: #fff;
          overflow: hidden;
          box-shadow:
            0 0 0 1px rgba(255, 255, 255, 0.08) inset,
            0 18px 40px -16px rgba(40, 15, 0, 0.6);
        }
        .ex-morph-pill .view {
          box-sizing: border-box;
          display: flex;
          align-items: center;
          gap: 12px;
          white-space: nowrap;
          font-size: 13.5px;
          font-weight: 600;
        }
        .ex-morph-pill .idle {
          height: 40px;
          padding: 0 18px 0 14px;
          gap: 10px;
        }
        .ex-morph-pill .timer {
          height: 56px;
          padding: 0 20px 0 10px;
        }
        .ex-morph-pill .music {
          width: 300px;
          height: 76px;
          padding: 0 22px 0 12px;
        }
        .ex-morph-pill .search {
          width: 360px;
          height: 52px;
          padding: 0 12px 0 18px;
        }
        .ex-morph-pill .status {
          width: 8px;
          height: 8px;
          border-radius: 50%;
          background: #4ade80;
          box-shadow: 0 0 0 4px rgba(74, 222, 128, 0.2);
        }
        .ex-morph-pill .ring {
          width: 36px;
          height: 36px;
          transform: rotate(-90deg);
          fill: none;
          stroke-width: 4;
          stroke: rgba(255, 255, 255, 0.14);
        }
        .ex-morph-pill .arc {
          stroke: #ffb224;
          stroke-linecap: round;
        }
        .ex-morph-pill .label {
          color: rgba(255, 255, 255, 0.7);
        }
        .ex-morph-pill .clock {
          font-size: 20px;
          font-variant-numeric: tabular-nums;
          color: #ffb224;
          letter-spacing: -0.02em;
        }
        .ex-morph-pill .cover {
          flex: none;
          width: 52px;
          height: 52px;
          border-radius: 16px;
          background:
            radial-gradient(circle at 30% 30%, #ffe08a, transparent 45%),
            linear-gradient(135deg, #ff5a1f, #ff2e63 60%, #7c3aed);
        }
        .ex-morph-pill .track {
          flex: 1;
          display: flex;
          flex-direction: column;
          line-height: 1.3;
        }
        .ex-morph-pill .track b {
          font-size: 15px;
        }
        .ex-morph-pill .track small {
          font-size: 12.5px;
          font-weight: 500;
          color: rgba(255, 255, 255, 0.6);
        }
        .ex-morph-pill .bars {
          display: flex;
          align-items: center;
          gap: 3px;
          height: 24px;
        }
        .ex-morph-pill .bars i {
          width: 3.5px;
          height: 100%;
          border-radius: 2px;
          background: #ff7a45;
        }
        .ex-morph-pill .lens {
          flex: none;
          width: 18px;
          height: 18px;
          fill: none;
          stroke: rgba(255, 255, 255, 0.6);
          stroke-width: 2;
          stroke-linecap: round;
        }
        .ex-morph-pill input {
          flex: 1;
          min-width: 0;
          border: 0;
          outline: 0;
          background: none;
          color: #fff;
          font: 500 15px/1 var(--vp-font-family-base);
        }
        .ex-morph-pill input::placeholder {
          color: rgba(255, 255, 255, 0.45);
        }
        .ex-morph-pill kbd {
          display: grid;
          place-items: center;
          width: 28px;
          height: 28px;
          border-radius: 10px;
          font-size: 13px;
          background: rgba(255, 255, 255, 0.1);
          color: rgba(255, 255, 255, 0.7);
        }
        .ex-morph-pill .modes {
          display: flex;
          gap: 8px;
        }
        .ex-morph-pill .modes .pill {
          cursor: pointer;
          text-transform: capitalize;
          font-family: inherit;
        }
        :root.dark .ex-morph-pill .island {
          background: #000;
          box-shadow:
            0 0 0 1px rgba(255, 255, 255, 0.14) inset,
            0 18px 40px -16px #000;
        }
      </style>
    </div>
  </template>
}

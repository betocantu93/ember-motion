// One pill is rendered inside whichever tab is active. Because every pill has
// the same `@layoutId`, Motion glides it from the old tab to the new one. The
// panel slides in from the side you're heading to, via `@custom`.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

interface Tab {
  id: string;
  label: string;
  stat: string;
  unit: string;
  note: string;
  bars: number[];
}

const tabs: Tab[] = [
  {
    id: 'overview',
    label: 'Overview',
    stat: '12,480',
    unit: 'visitors this week',
    note: 'Up 18% on last week',
    bars: [40, 55, 48, 70, 62, 88, 100],
  },
  {
    id: 'revenue',
    label: 'Revenue',
    stat: '$8,210',
    unit: 'in sales',
    note: 'Best Thursday on record',
    bars: [30, 42, 65, 100, 58, 72, 80],
  },
  {
    id: 'orders',
    label: 'Orders',
    stat: '342',
    unit: 'orders shipped',
    note: '96% left within a day',
    bars: [80, 60, 72, 50, 90, 66, 100],
  },
  {
    id: 'reviews',
    label: 'Reviews',
    stat: '4.9',
    unit: 'average rating',
    note: '27 new five-star reviews',
    bars: [60, 70, 75, 82, 88, 94, 100],
  },
];

export default class Tabs extends Component {
  @tracked index = 0;
  @tracked direction = 1;

  get tab() {
    return tabs[this.index]!;
  }

  isActive = (index: number) => index === this.index;

  select = (index: number) => {
    this.direction = index > this.index ? 1 : -1;
    this.index = index;
  };

  panel = {
    enter: (direction: number) => ({
      x: direction * 48,
      opacity: 0,
      filter: 'blur(4px)',
    }),
    center: { x: 0, opacity: 1, filter: 'blur(0px)' },
    exit: (direction: number) => ({
      x: direction * -48,
      opacity: 0,
      filter: 'blur(4px)',
    }),
  };

  <template>
    <div class="ex-tabs">
      <div class="tablist" role="tablist">
        {{#each tabs key="id" as |tab i|}}
          <button
            type="button"
            role="tab"
            class="tab {{if (this.isActive i) 'active'}}"
            aria-selected={{if (this.isActive i) "true" "false"}}
            {{on "click" (fn this.select i)}}
          >
            {{#if (this.isActive i)}}
              <motion.span
                class="pill-bg"
                @layoutId="tab-pill"
                @style={{hash borderRadius=999}}
                @transition={{hash type="spring" visualDuration=0.3 bounce=0.2}}
              />
            {{/if}}
            <span class="label">{{tab.label}}</span>
          </button>
        {{/each}}
      </div>

      <div class="panel" role="tabpanel">
        <AnimatePresence
          @mode="wait"
          @custom={{this.direction}}
          @initial={{false}}
        >
          {{#each (array this.tab) key="id" as |tab|}}
            <motion.div
              class="content"
              @custom={{this.direction}}
              @variants={{this.panel}}
              @initial="enter"
              @animate="center"
              @exit="exit"
              @transition={{hash duration=0.18}}
            >
              <div>
                <div class="stat">{{tab.stat}}</div>
                <div class="unit">{{tab.unit}}</div>
                <div class="note">{{tab.note}}</div>
              </div>
              <div class="bars" aria-hidden="true">
                {{#each tab.bars as |height i|}}
                  <motion.i
                    @initial={{hash scaleY=0}}
                    @animate={{hash scaleY=1}}
                    @transition={{hash
                      type="spring"
                      bounce=0.35
                      delay=(delay i)
                    }}
                    @style={{hash height=(percent height)}}
                  />
                {{/each}}
              </div>
            </motion.div>
          {{/each}}
        </AnimatePresence>
      </div>

      <style>
        .ex-tabs {
          width: min(100%, 460px);
          display: flex;
          flex-direction: column;
          gap: 14px;
        }
        .ex-tabs .tablist {
          display: flex;
          padding: 4px;
          border-radius: 999px;
          background: var(--vp-c-default-soft);
          border: 1px solid var(--vp-c-divider);
        }
        .ex-tabs .tab {
          position: relative;
          flex: 1;
          height: 34px;
          border: 0;
          border-radius: 999px;
          background: none;
          font: 600 13px/1 var(--vp-font-family-base);
          color: var(--vp-c-text-2);
          cursor: pointer;
          transition: color 0.2s;
        }
        .ex-tabs .tab:hover {
          color: var(--vp-c-text-1);
        }
        .ex-tabs .tab.active {
          color: #fff;
        }
        .ex-tabs .tab:focus-visible {
          outline: 2px solid var(--vp-c-brand-1);
          outline-offset: 2px;
        }
        .ex-tabs .pill-bg {
          position: absolute;
          inset: 0;
          background: var(--em-gradient);
          box-shadow: 0 8px 18px -8px rgba(var(--em-glow), 0.8);
        }
        .ex-tabs .label {
          position: relative;
        }
        .ex-tabs .panel {
          height: 170px;
          border-radius: 20px;
          overflow: hidden;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: var(--em-shadow);
        }
        .ex-tabs .content {
          box-sizing: border-box;
          height: 100%;
          padding: 22px 24px;
          display: flex;
          justify-content: space-between;
          gap: 16px;
        }
        .ex-tabs .stat {
          font-size: 40px;
          font-weight: 750;
          letter-spacing: -0.03em;
          line-height: 1.1;
        }
        .ex-tabs .unit {
          color: var(--vp-c-text-2);
          font-size: 13px;
        }
        .ex-tabs .note {
          display: inline-block;
          margin-top: 18px;
          padding: 3px 10px;
          border-radius: 999px;
          font-size: 12px;
          font-weight: 600;
          color: var(--vp-c-brand-1);
          background: var(--vp-c-brand-soft);
        }
        .ex-tabs .bars {
          display: flex;
          align-items: flex-end;
          gap: 7px;
          height: 100%;
        }
        .ex-tabs .bars i {
          width: 16px;
          border-radius: 6px;
          background: var(--em-gradient);
          transform-origin: bottom;
        }
      </style>
    </div>
  </template>
}

const delay = (index: number) => 0.1 + index * 0.04;
const percent = (value: number) => `${value}%`;

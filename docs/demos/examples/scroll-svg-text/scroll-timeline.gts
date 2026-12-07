// Two kinds of scroll animation in one panel. The winding line is scroll-linked:
// its pathLength follows scrollYProgress through a spring. The stops are
// scroll-triggered: @whileInView switches a variant, which staggers its children.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useScroll, useSpring } from 'ember-motion';

const STEP = 150; // height of one stop, in px

const stops = [
  {
    time: '06:10',
    title: 'First light',
    text: 'Coffee on the camp stove while the valley is still blue.',
  },
  {
    time: '09:30',
    title: 'Ridge line',
    text: 'Six kilometres of switchbacks, then the whole range opens up.',
  },
  {
    time: '13:00',
    title: 'Summit lunch',
    text: 'Bread, cheese and a view worth every step.',
  },
  {
    time: '17:45',
    title: 'Golden descent',
    text: 'Long shadows and warm rock all the way down.',
  },
  {
    time: '21:00',
    title: 'Campfire',
    text: 'Embers, stories and more stars than sky.',
  },
].map((stop, i) => ({ ...stop, top: i * STEP }));

// One S-curve per stop; each curve crosses x=24 at its midpoint, where the dot sits.
const trail =
  'M24 0' +
  stops
    .map(
      (stop) =>
        `C64 ${stop.top + 50} -16 ${stop.top + 100} 24 ${stop.top + STEP}`,
    )
    .join('');

const stop = {
  hidden: {},
  show: { transition: { staggerChildren: 0.09 } },
};
const dot = {
  hidden: { scale: 0 },
  show: { scale: 1, transition: { type: 'spring', bounce: 0.6 } },
};
const rise = {
  hidden: { opacity: 0, x: 36, filter: 'blur(6px)' },
  show: {
    opacity: 1,
    x: 0,
    filter: 'blur(0px)',
    transition: { type: 'spring', bounce: 0.25 },
  },
};

export default class ScrollTimeline extends Component {
  panel = createRef();
  progress = useSpring(
    useScroll(this, { container: this.panel }).scrollYProgress,
    {
      stiffness: 120,
      damping: 24,
    },
  );

  <template>
    <div class="ex-timeline">
      <div
        class="panel"
        tabindex="0"
        aria-label="Scrollable timeline"
        {{this.panel}}
      >
        <p class="hint">A day on the mountain · scroll ↓</p>
        <div class="stops">
          <svg width="48" height="750" aria-hidden="true">
            <path d={{trail}} class="ghost" />
            <motion.path
              d={{trail}}
              class="ink"
              @style={{hash pathLength=this.progress}}
            />
          </svg>
          {{#each stops as |item|}}
            <motion.article
              style="top: {{item.top}}px"
              @variants={{stop}}
              @initial="hidden"
              @whileInView="show"
              @viewport={{hash root=this.panel amount=0.7}}
            >
              <motion.i @variants={{dot}} />
              <motion.time @variants={{rise}}>{{item.time}}</motion.time>
              <motion.h4 @variants={{rise}}>{{item.title}}</motion.h4>
              <motion.p @variants={{rise}}>{{item.text}}</motion.p>
            </motion.article>
          {{/each}}
        </div>
      </div>
    </div>
    <style>
      .ex-timeline {
        width: min(100%, 440px);
      }
      .ex-timeline .panel {
        height: 340px;
        overflow-y: auto;
        scrollbar-width: none;
        padding: 0 22px 60px;
        border-radius: 20px;
        border: 1px solid var(--vp-c-divider);
        background: var(--demo-surface, #fff);
        box-shadow: var(--em-shadow);
      }
      .ex-timeline .hint {
        margin: 0;
        padding: 22px 0 60px;
        text-align: center;
        font-size: 13px;
        font-weight: 600;
        color: var(--vp-c-text-2);
      }
      .ex-timeline .stops {
        position: relative;
        height: 750px;
      }
      .ex-timeline svg {
        position: absolute;
        top: 0;
        left: 0;
        overflow: visible;
      }
      .ex-timeline path {
        fill: none;
        stroke-width: 3;
        stroke-linecap: round;
      }
      .ex-timeline .ghost {
        stroke: var(--vp-c-default-soft, rgba(120, 96, 78, 0.14));
      }
      .ex-timeline .ink {
        stroke: #ff5a1f;
      }
      .ex-timeline article {
        position: absolute;
        left: 0;
        right: 0;
        height: 150px;
        padding-left: 64px;
        display: flex;
        flex-direction: column;
        justify-content: center;
      }
      .ex-timeline article i {
        position: absolute;
        left: 15px;
        top: 66px;
        width: 18px;
        height: 18px;
        border-radius: 50%;
        background: var(--em-gradient);
        border: 3px solid var(--demo-surface, #fff);
        box-shadow:
          0 0 0 2px #ff5a1f,
          0 6px 14px -4px rgba(255, 90, 31, 0.9);
      }
      .ex-timeline time {
        align-self: flex-start;
        font: 700 11px/1 var(--vp-font-family-mono);
        color: var(--vp-c-brand-1);
        padding: 4px 8px;
        border-radius: 6px;
        background: var(--vp-c-brand-soft);
      }
      .ex-timeline h4 {
        margin: 8px 0 2px;
        font-size: 18px;
        font-weight: 750;
        letter-spacing: -0.02em;
        color: var(--vp-c-text-1);
      }
      .ex-timeline p {
        margin: 0;
        font-size: 13px;
        line-height: 1.5;
        color: var(--vp-c-text-2);
      }
    </style>
  </template>
}

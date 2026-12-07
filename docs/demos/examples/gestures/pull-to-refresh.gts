// Pull to refresh. The feed drags on y with elastic resistance. Its y motion
// value drives the indicator through useTransform; releasing past the
// threshold holds the feed open with animate() until the "request" finishes.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import {
  motion,
  animate,
  trackedValue,
  useMotionValue,
  useTransform,
} from 'ember-motion';

const THRESHOLD = 64;
const fresh = [
  'Fog lifting over the ridge',
  'Fresh tracks by the creek',
  'Coffee is on at camp',
  'Trail crew fixed the bridge',
];

export default class PullToRefresh extends Component {
  @tracked notes = [
    { id: 4, text: 'Wildflowers out past mile four', time: '12m' },
    { id: 3, text: 'Ranger says snow by Friday', time: '40m' },
    { id: 2, text: 'North loop is muddy but open', time: '1h' },
    { id: 1, text: 'Saw two herons at the lake', time: '3h' },
  ];
  @tracked isRefreshing = false;

  y = useMotionValue(0);
  spin = useTransform(this.y, [0, THRESHOLD], [-120, 180]);
  reveal = useTransform(this.y, [8, THRESHOLD], [0, 1]);
  indicatorY = useTransform(this.y, (y: number) => y / 2 - 22);

  // Tracked copy of y, so the status text can react to it.
  pull = trackedValue(this, this.y);

  get isArmed() {
    return this.pull.current >= THRESHOLD;
  }

  get status() {
    if (this.isRefreshing) return 'Checking the trail…';
    return this.isArmed ? 'Release to refresh' : 'Pull down to refresh';
  }

  release = async () => {
    if (!this.isArmed) return;
    this.isRefreshing = true;
    // Takes over from the drag's own snap back animation.
    animate(this.y, THRESHOLD, { type: 'spring', stiffness: 300, damping: 26 });
    await new Promise((resolve) => setTimeout(resolve, 1300));
    const id = this.notes[0]!.id + 1;
    this.notes = [
      { id, text: fresh[id % fresh.length]!, time: 'now' },
      ...this.notes,
    ].slice(0, 5);
    this.isRefreshing = false;
    animate(this.y, 0, { type: 'spring', stiffness: 260, damping: 24 });
  };

  <template>
    <div class="ex-pull">
      <header>Trail notes</header>
      <div class="viewport">
        <motion.div
          class="indicator {{if this.isRefreshing 'busy'}}"
          @style={{hash y=this.indicatorY opacity=this.reveal}}
        >
          <motion.svg
            viewBox="0 0 24 24"
            aria-hidden="true"
            @style={{hash rotate=this.spin}}
          >
            <path d="M20 12a8 8 0 1 1-2.6-5.9M20 4v4.5h-4.5" />
          </motion.svg>
          <span role="status">{{this.status}}</span>
        </motion.div>

        <motion.ul
          class="feed"
          @drag={{if this.isRefreshing false "y"}}
          @dragConstraints={{hash top=0 bottom=0}}
          @dragElastic={{hash top=0 bottom=0.45}}
          @onDragEnd={{this.release}}
          @style={{hash y=this.y}}
        >
          {{#each this.notes key="id" as |note|}}
            <motion.li
              @initial={{hash opacity=0 scale=0.9 y=-20}}
              @animate={{hash opacity=1 scale=1 y=0}}
              @transition={{hash type="spring" stiffness=380 damping=24}}
              @layout="position"
            >
              <i></i>
              <span>{{note.text}}</span>
              <time>{{note.time}}</time>
            </motion.li>
          {{/each}}
        </motion.ul>
      </div>
    </div>

    <style>
      .ex-pull {
        width: 300px;
        border-radius: 26px;
        overflow: hidden;
        background: var(--demo-surface, #fff);
        border: 1px solid var(--vp-c-divider);
        box-shadow:
          0 1px 2px rgba(60, 30, 10, 0.06),
          0 24px 48px -24px rgba(60, 30, 10, 0.4);
      }
      :root.dark .ex-pull {
        background: #1f1a18;
        box-shadow: 0 24px 48px -24px #000;
      }
      .ex-pull header {
        position: relative;
        z-index: 1;
        padding: 14px 18px 12px;
        font-size: 16px;
        font-weight: 750;
        letter-spacing: -0.01em;
        color: var(--vp-c-text-1);
        background: inherit;
        border-bottom: 1px solid var(--vp-c-divider);
      }
      .ex-pull .viewport {
        position: relative;
        height: 290px;
        overflow: hidden;
        background: rgba(var(--em-glow), 0.07);
      }
      .ex-pull .indicator {
        position: absolute;
        top: 0;
        left: 0;
        right: 0;
        height: 44px;
        display: flex;
        align-items: center;
        justify-content: center;
        gap: 8px;
        font-size: 12.5px;
        font-weight: 600;
        color: var(--vp-c-brand-1);
      }
      .ex-pull .indicator svg {
        width: 18px;
        height: 18px;
        fill: none;
        stroke: currentColor;
        stroke-width: 2.2;
        stroke-linecap: round;
        stroke-linejoin: round;
      }
      .ex-pull .indicator.busy svg {
        animation: ex-pull-spin 0.7s linear infinite;
      }
      @keyframes ex-pull-spin {
        to {
          rotate: 360deg;
        }
      }
      .ex-pull .feed {
        list-style: none;
        margin: 0;
        padding: 0;
        min-height: 100%;
        background: var(--demo-surface, #fff);
        cursor: grab;
        touch-action: none;
        user-select: none;
        box-shadow: 0 -10px 20px -14px rgba(60, 30, 10, 0.35);
      }
      :root.dark .ex-pull .feed {
        background: #1f1a18;
      }
      .ex-pull .feed:active {
        cursor: grabbing;
      }
      .ex-pull li {
        display: flex;
        align-items: center;
        gap: 12px;
        margin: 0;
        padding: 14px 18px;
        font-size: 13.5px;
        font-weight: 550;
        color: var(--vp-c-text-1);
        border-bottom: 1px solid var(--vp-c-divider);
      }
      .ex-pull li + li {
        margin-top: 0;
      }
      .ex-pull li i {
        flex: none;
        width: 30px;
        height: 30px;
        border-radius: 10px;
        background: var(--em-gradient);
        opacity: 0.9;
      }
      .ex-pull li span {
        flex: 1;
        min-width: 0;
        line-height: 1.35;
      }
      .ex-pull li time {
        font-size: 12px;
        font-weight: 500;
        color: var(--vp-c-text-3);
      }
    </style>
  </template>
}

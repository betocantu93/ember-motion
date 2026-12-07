// A marquee that listens to scrolling. Each row advances a motion value every
// frame (useAnimationFrame) and wraps it, so it loops forever. Scroll velocity,
// smoothed by a spring, speeds the rows up, reverses them and makes them lean.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import type { MotionValue } from 'ember-motion';
import {
  motion,
  createRef,
  useAnimationFrame,
  useMotionValue,
  useScroll,
  useSpring,
  useTransform,
  useVelocity,
  wrap,
} from 'ember-motion';

const copies = [1, 2, 3, 4];

interface RowSignature {
  Args: { speed: number; boost: MotionValue<number> };
  Blocks: { default: [] };
}

class Row extends Component<RowSignature> {
  direction = 1;
  position = useMotionValue(0, this);
  // Four copies sit side by side: sliding by one copy's width (25%) is seamless.
  x = useTransform(this.position, (v: number) => `${wrap(-50, -25, v)}%`);

  tick = useAnimationFrame(this, (_time, delta) => {
    const boost = this.args.boost.get();
    if (boost < 0) this.direction = -1;
    else if (boost > 0) this.direction = 1;
    const perSecond = this.args.speed * this.direction * (1 + Math.abs(boost));
    this.position.set(this.position.get() + perSecond * (delta / 1000));
  });

  <template>
    <motion.div class="row" @style={{hash x=this.x}}>
      {{#each copies}}<span>{{yield}}</span>{{/each}}
    </motion.div>
  </template>
}

export default class Marquee extends Component {
  panel = createRef();
  scrollY = useScroll(this, { container: this.panel }).scrollY;
  velocity = useSpring(useVelocity(this.scrollY, this), {
    stiffness: 400,
    damping: 50,
  });
  boost = useTransform(this.velocity, [-1000, 0, 1000], [-6, 0, 6], {
    clamp: false,
  });
  skewX = useTransform(this.velocity, [-1500, 0, 1500], [18, 0, -18]);

  <template>
    <div class="ex-marquee">
      <div
        class="panel"
        tabindex="0"
        aria-label="Scroll to change the marquee's speed"
        {{this.panel}}
      >
        <div class="track">
          <motion.div class="pinned" @style={{hash skewX=this.skewX}}>
            <Row @speed={{-3}} @boost={{this.boost}}>Strike a match
              <i>✦</i>
              Feed the fire
              <i>✦</i></Row>
            <Row @speed={{3}} @boost={{this.boost}}>Scroll faster
              <i>✺</i>
              Now go back
              <i>✺</i></Row>
            <small>scroll ↓ to speed up · ↑ to reverse</small>
          </motion.div>
        </div>
      </div>
    </div>
    <style>
      .ex-marquee {
        width: min(100%, 560px);
      }
      .ex-marquee .panel {
        height: 280px;
        overflow-y: auto;
        scrollbar-width: none;
        border-radius: 20px;
        background: #1a1210;
        box-shadow: 0 24px 50px -28px rgba(255, 90, 31, 0.7);
      }
      .ex-marquee .track {
        height: 2400px;
      }
      .ex-marquee .pinned {
        position: sticky;
        top: 0;
        height: 280px;
        overflow: hidden;
        display: flex;
        flex-direction: column;
        justify-content: center;
        gap: 6px;
      }
      .ex-marquee .row {
        display: flex;
        width: max-content;
        font-size: 52px;
        line-height: 1.15;
        font-weight: 850;
        letter-spacing: -0.04em;
        text-transform: uppercase;
        white-space: nowrap;
        color: #fff3e6;
      }
      .ex-marquee .row:nth-child(2) {
        color: transparent;
        -webkit-text-stroke: 1.5px #ffb224;
      }
      .ex-marquee .row span {
        padding-right: 0.3em;
      }
      .ex-marquee .row i {
        font-style: normal;
        color: #ff5a1f;
        -webkit-text-stroke: 0;
      }
      .ex-marquee small {
        position: absolute;
        inset: auto 0 14px;
        text-align: center;
        font-size: 12px;
        font-weight: 600;
        color: rgba(255, 243, 230, 0.55);
      }
    </style>
  </template>
}

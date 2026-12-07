// One scroll position drives everything: useScroll tracks the panel, and each
// layer maps scrollYProgress to its own distance with useTransform, so near
// hills travel further than far ones. The progress bar follows through a spring.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import {
  motion,
  MotionText,
  createRef,
  useScroll,
  useSpring,
  useTransform,
  useMotionTemplate,
} from 'ember-motion';

const stars = Array.from({ length: 28 }, (_, i) => ({
  x: (i * 137.5) % 560,
  y: (i * 61.8) % 150,
  r: 0.6 + ((i * 7) % 10) / 9,
}));

export default class Parallax extends Component {
  panel = createRef();
  progress = useScroll(this, { container: this.panel }).scrollYProgress;
  smooth = useSpring(this.progress, {
    stiffness: 140,
    damping: 26,
    restDelta: 0.001,
  });
  percent = useTransform(this.smooth, (p: number) => Math.round(p * 100));

  // Golden hour, then dusk, then night.
  skyTop = useTransform(
    this.progress,
    [0, 0.5, 1],
    ['#ffcf7a', '#ff6a3d', '#150f2e'],
  );
  skyBottom = useTransform(
    this.progress,
    [0, 0.5, 1],
    ['#ffe9c4', '#ffb224', '#4a1d4f'],
  );
  sky = useMotionTemplate`linear-gradient(${this.skyTop}, ${this.skyBottom})`;

  sunY = useTransform(this.progress, [0, 0.7], [0, 190]);
  moonY = useTransform(this.progress, [0.5, 1], [140, 0]);
  starsOpacity = useTransform(this.progress, [0.5, 0.9], [0, 1]);
  birdsX = useTransform(this.progress, [0, 0.6], [0, 420]);
  farX = useTransform(this.progress, [0, 1], [0, -50]);
  midX = useTransform(this.progress, [0, 1], [0, -130]);
  nearX = useTransform(this.progress, [0, 1], [0, -260]);

  dayText = useTransform(this.progress, [0, 0.2, 0.3], [1, 1, 0]);
  duskText = useTransform(this.progress, [0.3, 0.42, 0.6, 0.7], [0, 1, 1, 0]);
  nightText = useTransform(this.progress, [0.72, 0.88], [0, 1]);
  hint = useTransform(this.progress, [0, 0.08], [1, 0]);

  <template>
    <div class="ex-parallax">
      <div
        class="panel"
        tabindex="0"
        aria-label="Scrollable sunset scene"
        {{this.panel}}
      >
        <div class="track">
          <motion.div class="scene" @style={{hash background=this.sky}}>
            <svg
              viewBox="0 0 560 300"
              preserveAspectRatio="xMidYMax slice"
              aria-hidden="true"
            >
              <motion.g @style={{hash opacity=this.starsOpacity}}>
                {{#each stars as |star|}}
                  <circle
                    cx={{star.x}}
                    cy={{star.y}}
                    r={{star.r}}
                    fill="#fff"
                  />
                {{/each}}
              </motion.g>
              <motion.g @style={{hash y=this.moonY opacity=this.starsOpacity}}>
                <circle cx="430" cy="62" r="20" fill="#fff4dc" />
                <circle cx="438" cy="56" r="17" fill="#2a1840" />
              </motion.g>
              <motion.circle
                cx="280"
                cy="96"
                r="38"
                fill="#fff3c9"
                @style={{hash y=this.sunY}}
              />
              <motion.g
                fill="none"
                stroke="#3b1d2c"
                stroke-width="2"
                stroke-linecap="round"
                @style={{hash x=this.birdsX}}
              >
                <path d="M40 70 q8 -9 14 0 q6 -9 14 0" />
                <path d="M78 52 q6 -7 11 0 q5 -7 11 0" />
                <path d="M96 84 q5 -6 9 0 q4 -6 9 0" />
              </motion.g>
              <motion.path
                fill="#e2573a"
                opacity="0.55"
                @style={{hash x=this.farX}}
                d="M0 300V200Q70 150 140 190T290 170T440 195T610 160V300Z"
              />
              <motion.path
                fill="#a82d4a"
                opacity="0.8"
                @style={{hash x=this.midX}}
                d="M0 300V235Q90 185 180 225T360 205T540 235T700 200V300Z"
              />
              <motion.path
                fill="#3b1232"
                @style={{hash x=this.nearX}}
                d="M0 300V265Q110 225 220 262T440 245T660 270T830 240V300Z"
              />
            </svg>
            <motion.h3 @style={{hash opacity=this.dayText}}>Golden hour</motion.h3>
            <motion.h3 @style={{hash opacity=this.duskText}}>The sun dips</motion.h3>
            <motion.h3 @style={{hash opacity=this.nightText}}>Good night</motion.h3>
            <motion.span class="hint" @style={{hash opacity=this.hint}}>scroll ↓</motion.span>
            <span class="percent"><MotionText @value={{this.percent}} />%</span>
            <motion.div class="bar" @style={{hash scaleX=this.smooth}} />
          </motion.div>
        </div>
      </div>
    </div>
    <style>
      .ex-parallax {
        width: min(100%, 560px);
      }
      .ex-parallax .panel {
        height: 320px;
        overflow-y: auto;
        border-radius: 20px;
        scrollbar-width: none;
        box-shadow: 0 24px 50px -24px rgba(120, 30, 20, 0.55);
      }
      .ex-parallax .track {
        height: 1500px;
      }
      .ex-parallax .scene {
        position: sticky;
        top: 0;
        height: 320px;
        overflow: hidden;
      }
      .ex-parallax svg {
        position: absolute;
        inset: 0;
        width: 100%;
        height: 100%;
      }
      .ex-parallax h3 {
        position: absolute;
        inset: 22px 0 auto;
        margin: 0;
        padding: 0;
        border: 0;
        text-align: center;
        font-size: 26px;
        font-weight: 800;
        letter-spacing: -0.03em;
        color: #fff;
        text-shadow: 0 2px 18px rgba(80, 10, 30, 0.45);
      }
      .ex-parallax .hint,
      .ex-parallax .percent {
        position: absolute;
        bottom: 16px;
        font-size: 12px;
        font-weight: 700;
        color: #fff;
        padding: 4px 10px;
        border-radius: 99px;
        background: rgba(255, 255, 255, 0.16);
        backdrop-filter: blur(6px);
      }
      .ex-parallax .hint {
        left: 50%;
        translate: -50%;
      }
      .ex-parallax .percent {
        right: 14px;
        font-variant-numeric: tabular-nums;
      }
      .ex-parallax .bar {
        position: absolute;
        inset: 0 0 auto;
        height: 5px;
        transform-origin: 0 50%;
        background: linear-gradient(90deg, #fff, #ffb224);
      }
    </style>
  </template>
}

// 3D tilt card. The pointer position (0 to 1 on each axis) is sprung, then
// mapped to rotateX/rotateY with useTransform. useMotionTemplate builds the
// glare's radial-gradient and the shadow from the same two values.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  useMotionTemplate,
  useMotionValue,
  useSpring,
  useTransform,
} from 'ember-motion';

const soft = { stiffness: 220, damping: 18, mass: 0.6 };

export default class TiltCard extends Component {
  pointerX = useMotionValue(0.5);
  pointerY = useMotionValue(0.5);
  x = useSpring(this.pointerX, soft);
  y = useSpring(this.pointerY, soft);

  rotateX = useTransform(this.y, [0, 1], [18, -18]);
  rotateY = useTransform(this.x, [0, 1], [-18, 18]);

  glareX = useTransform(this.x, [0, 1], [0, 100]);
  glareY = useTransform(this.y, [0, 1], [0, 100]);
  glare = useMotionTemplate`radial-gradient(circle at ${this.glareX}% ${this.glareY}%, rgba(255, 255, 255, 0.55), transparent 55%)`;
  glareOpacity = useSpring(0, soft);

  // The shadow falls away from the raised edge.
  shadowX = useTransform(this.x, [0, 1], [26, -26]);
  shadowY = useTransform(this.y, [0, 1], [10, -34]);
  shadow = useMotionTemplate`${this.shadowX}px ${this.shadowY}px 44px -14px rgba(160, 40, 0, 0.55)`;

  track = (event: PointerEvent) => {
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    this.pointerX.set((event.clientX - box.left) / box.width);
    this.pointerY.set((event.clientY - box.top) / box.height);
    this.glareOpacity.set(1);
  };

  reset = () => {
    this.pointerX.set(0.5);
    this.pointerY.set(0.5);
    this.glareOpacity.set(0);
  };

  <template>
    <div
      class="ex-tilt"
      {{on "pointermove" this.track}}
      {{on "pointerleave" this.reset}}
    >
      <motion.div
        class="pass"
        @style={{hash
          rotateX=this.rotateX
          rotateY=this.rotateY
          boxShadow=this.shadow
        }}
        @whileHover={{hash scale=1.06}}
        @whileTap={{hash scale=0.98}}
        @transition={{hash type="spring" stiffness=300 damping=20}}
      >
        <div class="rings" aria-hidden="true"></div>
        <svg class="mark" viewBox="0 0 24 24" aria-hidden="true">
          <path
            d="M12 2c1.2 3.6 5.5 6 5.5 11a5.5 5.5 0 0 1-11 0c0-2 .8-3.4 1.9-4.5.4 1.4 1.2 2.3 2 2.7C10.2 8.6 11.3 5.6 12 2z"
          />
        </svg>
        <span class="tier">Founding member</span>
        <span class="title">Ember Pass</span>
        <span class="number">0427 · 1986 · 3310</span>
        <motion.div
          class="glare"
          @style={{hash backgroundImage=this.glare opacity=this.glareOpacity}}
        />
      </motion.div>
    </div>

    <style>
      .ex-tilt {
        padding: 36px 60px;
        perspective: 900px;
      }
      .ex-tilt .pass {
        position: relative;
        width: 300px;
        height: 188px;
        border-radius: 20px;
        color: #fff;
        cursor: pointer;
        user-select: none;
        transform-style: preserve-3d;
        background:
          radial-gradient(120% 90% at 0% 0%, #ffb224 0%, transparent 55%),
          radial-gradient(120% 120% at 100% 100%, #ff2e63 0%, transparent 60%),
          #ff5a1f;
      }
      .ex-tilt .pass > * {
        position: absolute;
      }
      .ex-tilt .rings {
        inset: 0;
        border-radius: inherit;
        opacity: 0.35;
        background: repeating-radial-gradient(
          circle at 85% 20%,
          transparent 0 13px,
          rgba(255, 255, 255, 0.5) 13px 14px
        );
        mask-image: linear-gradient(120deg, transparent 35%, #000);
      }
      .ex-tilt .mark {
        top: 20px;
        left: 22px;
        width: 40px;
        height: 40px;
        fill: #fff;
        filter: drop-shadow(0 6px 8px rgba(120, 20, 0, 0.45));
        transform: translateZ(50px);
      }
      .ex-tilt .tier {
        top: 26px;
        right: 22px;
        padding: 3px 10px;
        border-radius: 99px;
        font-size: 11px;
        font-weight: 650;
        letter-spacing: 0.04em;
        text-transform: uppercase;
        background: rgba(255, 255, 255, 0.22);
        transform: translateZ(28px);
      }
      .ex-tilt .title {
        left: 22px;
        bottom: 44px;
        font-size: 26px;
        font-weight: 750;
        letter-spacing: -0.02em;
        text-shadow: 0 6px 14px rgba(120, 20, 0, 0.4);
        transform: translateZ(60px);
      }
      .ex-tilt .number {
        left: 22px;
        bottom: 20px;
        font: 500 13px/1.4 var(--vp-font-family-mono);
        opacity: 0.85;
        transform: translateZ(34px);
      }
      .ex-tilt .glare {
        inset: 0;
        border-radius: inherit;
        mix-blend-mode: soft-light;
        pointer-events: none;
        transform: translateZ(1px);
      }
    </style>
  </template>
}

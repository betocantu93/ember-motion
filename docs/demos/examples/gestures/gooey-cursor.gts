// Gooey cursor. Three blobs chase the pointer on springs of different
// stiffness, and an SVG "goo" filter fuses them. useVelocity stretches the
// leading blob along its direction of travel.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  useMotionValue,
  useSpring,
  useTransform,
  useVelocity,
} from 'ember-motion';

export default class GooeyCursor extends Component {
  pointerX = useMotionValue(0);
  pointerY = useMotionValue(0);

  headX = useSpring(this.pointerX, { stiffness: 420, damping: 30 });
  headY = useSpring(this.pointerY, { stiffness: 420, damping: 30 });
  bodyX = useSpring(this.pointerX, { stiffness: 150, damping: 18 });
  bodyY = useSpring(this.pointerY, { stiffness: 150, damping: 18 });
  tailX = useSpring(this.pointerX, { stiffness: 70, damping: 13 });
  tailY = useSpring(this.pointerY, { stiffness: 70, damping: 13 });

  velocityX = useVelocity(this.headX, this);
  velocityY = useVelocity(this.headY, this);
  motionXY = [this.velocityX, this.velocityY];
  // Point along the direction of travel, and stretch in proportion to speed.
  angle = useTransform(
    this.motionXY,
    ([x, y]: number[]) => (Math.atan2(y!, x!) * 180) / Math.PI,
  );
  stretch = useTransform(
    this.motionXY,
    ([x, y]: number[]) => 1 + Math.min(Math.hypot(x!, y!) / 1600, 0.8),
  );
  squash = useTransform(this.stretch, (stretch: number) => 1 / stretch);

  // Measure from the center of the stage, where the blobs rest.
  track = (event: PointerEvent) => {
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    this.pointerX.set(event.clientX - box.left - box.width / 2);
    this.pointerY.set(event.clientY - box.top - box.height / 2);
  };

  rest = () => {
    this.pointerX.set(0);
    this.pointerY.set(0);
  };

  <template>
    <div
      class="ex-goo"
      {{on "pointermove" this.track}}
      {{on "pointerleave" this.rest}}
    >
      <div class="blobs" aria-hidden="true">
        <motion.i class="tail" @style={{hash x=this.tailX y=this.tailY}} />
        <motion.i class="body" @style={{hash x=this.bodyX y=this.bodyY}} />
        <motion.div
          class="head"
          @style={{hash x=this.headX y=this.headY rotate=this.angle}}
        >
          <motion.i @style={{hash scaleX=this.stretch scaleY=this.squash}} />
        </motion.div>
      </div>
      <p>Move fast.<br />Stay smooth.</p>

      <svg width="0" height="0" aria-hidden="true">
        <filter id="ex-goo-filter">
          <feGaussianBlur in="SourceGraphic" stdDeviation="9" />
          <feColorMatrix
            values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 22 -9"
          />
        </filter>
      </svg>
    </div>

    <style>
      .ex-goo {
        position: relative;
        display: grid;
        place-items: center;
        width: 100%;
        height: 300px;
        border-radius: 20px;
        overflow: hidden;
        cursor: crosshair;
        touch-action: none;
        background: rgba(var(--em-glow), 0.06);
        border: 1px solid rgba(var(--em-glow), 0.16);
      }
      .ex-goo .blobs {
        position: absolute;
        inset: 0;
        filter: url(#ex-goo-filter);
      }
      .ex-goo .blobs > *,
      .ex-goo .head i {
        position: absolute;
        top: 50%;
        left: 50%;
        border-radius: 50%;
      }
      .ex-goo .tail {
        width: 30px;
        height: 30px;
        margin: -15px;
        background: #ffb224;
      }
      .ex-goo .body {
        width: 48px;
        height: 48px;
        margin: -24px;
        background: #ff8a1f;
      }
      .ex-goo .head {
        width: 0;
        height: 0;
      }
      .ex-goo .head i {
        width: 72px;
        height: 72px;
        margin: -36px;
        background: #ff4a2a;
      }
      .ex-goo p {
        position: relative;
        margin: 0;
        text-align: center;
        pointer-events: none;
        font-size: 34px;
        font-weight: 800;
        line-height: 1.15;
        letter-spacing: -0.03em;
        color: var(--vp-c-text-1);
        mix-blend-mode: multiply;
      }
      :root.dark .ex-goo p {
        mix-blend-mode: normal;
        text-shadow: 0 2px 12px rgba(0, 0, 0, 0.35);
      }
    </style>
  </template>
}

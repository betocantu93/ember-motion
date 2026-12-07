// A clock you can slow down. Every frame adds `delta * speed` to one motion
// value; each planet derives x, y, scale and zIndex from it with useTransform.
// Hovering springs the speed towards zero, so time eases to a crawl and back.
import Component from '@glimmer/component';
import { array, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  useAnimationFrame,
  useMotionValue,
  useSpring,
  useTransform,
} from 'ember-motion';

const forever = Infinity;
const TILT = 0.36; // squash the orbits to look at them from an angle

const specs = [
  { name: 'Cinder', radius: 62, size: 12, period: 3.2, color: '#ffb224' },
  { name: 'Ember', radius: 104, size: 20, period: 5.6, color: '#ff5a1f' },
  { name: 'Rosa', radius: 150, size: 16, period: 8.4, color: '#ff2e63' },
  { name: 'Violet', radius: 200, size: 26, period: 13, color: '#8b5cf6' },
];

export default class Orbit extends Component {
  clock = useMotionValue(0, this); // seconds of "solar system time"
  speed = useSpring(1, { stiffness: 90, damping: 20 });

  tick = useAnimationFrame(this, (_time, delta) => {
    this.clock.set(this.clock.get() + (delta / 1000) * this.speed.get());
  });

  planets = specs.map((spec, i) => {
    const angle = useTransform(
      this.clock,
      (t: number) => (t / spec.period + i * 0.3) * Math.PI * 2,
    );
    // depth runs from -1 (far side of the sun) to 1 (near side).
    const depth = useTransform(angle, (a: number) => Math.sin(a));
    return {
      ...spec,
      x: useTransform(angle, (a: number) => Math.cos(a) * spec.radius),
      y: useTransform(depth, (d: number) => d * spec.radius * TILT),
      scale: useTransform(depth, [-1, 1], [0.7, 1.25]),
      zIndex: useTransform(depth, (d: number) => (d > 0 ? 2 : 0)),
      ringStyle: `width: ${spec.radius * 2}px; height: ${spec.radius * 2 * TILT}px`,
      style: `width: ${spec.size}px; height: ${spec.size}px; margin: ${spec.size / -2}px; --color: ${spec.color}`,
    };
  });

  slow = () => this.speed.set(0.06);
  resume = () => this.speed.set(1);

  <template>
    <div
      class="ex-orbit"
      role="img"
      aria-label="Four planets orbiting a sun"
      {{on "pointerenter" this.slow}}
      {{on "pointerleave" this.resume}}
    >
      {{#each this.planets as |planet|}}
        <i class="ring" style={{planet.ringStyle}}></i>
      {{/each}}
      <motion.div
        class="sun"
        @animate={{hash scale=(array 1 1.08 1)}}
        @transition={{hash duration=3 repeat=forever ease="easeInOut"}}
      />
      {{#each this.planets as |planet|}}
        <motion.div
          class="planet"
          style={{planet.style}}
          @style={{hash
            x=planet.x
            y=planet.y
            scale=planet.scale
            zIndex=planet.zIndex
          }}
        />
      {{/each}}
      <small>hover to slow time</small>
    </div>
    <style>
      .ex-orbit {
        position: relative;
        width: min(100%, 520px);
        height: 280px;
        border-radius: 20px;
        overflow: hidden;
        display: grid;
        place-items: center;
        isolation: isolate;
        background: radial-gradient(70% 90% at 50% 50%, #3a1730, #150d1c 70%);
        box-shadow: 0 24px 50px -28px rgba(139, 92, 246, 0.8);
      }
      .ex-orbit > * {
        grid-area: 1 / 1;
      }
      .ex-orbit .ring {
        border: 1px solid rgba(255, 220, 200, 0.16);
        border-radius: 50%;
      }
      .ex-orbit .sun {
        z-index: 1;
        width: 54px;
        height: 54px;
        border-radius: 50%;
        background: radial-gradient(
          circle at 35% 30%,
          #fff3c9,
          #ffb224 45%,
          #ff5a1f
        );
        box-shadow:
          0 0 40px 8px rgba(255, 140, 40, 0.65),
          0 0 110px 30px rgba(255, 90, 31, 0.35);
      }
      .ex-orbit .planet {
        position: absolute;
        top: 50%;
        left: 50%;
        border-radius: 50%;
        background: radial-gradient(
          circle at 30% 28%,
          #fff 0%,
          var(--color) 38%,
          #1a0d18 130%
        );
        box-shadow: 0 0 14px 0 var(--color);
      }
      .ex-orbit small {
        align-self: end;
        margin-bottom: 12px;
        font-size: 12px;
        font-weight: 600;
        color: rgba(255, 235, 220, 0.5);
        z-index: 3;
      }
    </style>
  </template>
}

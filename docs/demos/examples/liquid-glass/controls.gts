// Liquid controls. At rest the thumbs are solid. Press one and it swells into
// a clear lens that refracts the track beneath it; its velocity stretches it,
// and loose springs let it wobble back to solid when you let go.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  MotionConfig,
  MotionText,
  trackedValue,
  useMotionTemplate,
  useMotionValue,
  useSpring,
  useTransform,
  useVelocity,
} from 'ember-motion';

const TRAVEL = 216; // How far the slider thumb can move.
const FLIP = 24; // How far the switch thumb moves.

// Refraction through backdrop-filter only renders in Chromium; others get blur.
const canRefract = Boolean(
  (
    navigator as { userAgentData?: { brands: { brand: string }[] } }
  ).userAgentData?.brands.some(({ brand }) => brand === 'Chromium'),
);

// A displacement map for a pill-shaped lens: red = x shift, green = y shift.
function lensMap(
  width: number,
  height: number,
  radius: number,
  bezel: number,
  zoom = 0,
) {
  const canvas = Object.assign(document.createElement('canvas'), {
    width,
    height,
  });
  const context = canvas.getContext('2d')!;
  const image = context.createImageData(width, height);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const dx = x + 0.5 - Math.min(Math.max(x + 0.5, radius), width - radius);
      const dy = y + 0.5 - Math.min(Math.max(y + 0.5, radius), height - radius);
      const distance = Math.hypot(dx, dy) || 1;
      const rim = Math.max(0, (distance - radius + bezel) / bezel);
      const bend = Math.min(
        1,
        (zoom * distance) / radius + (1 - zoom) * rim ** 2,
      );
      const i = (y * width + x) * 4;
      image.data[i] = 128 - (dx / distance) * bend * 127;
      image.data[i + 1] = 128 - (dy / distance) * bend * 127;
      image.data[i + 3] = 255;
    }
  }
  context.putImageData(image, 0, 0);
  return canvas.toDataURL();
}

// Stretch along the direction of travel; overshoot into a squash on arrival.
function liquid(x: ReturnType<typeof useMotionValue<number>>, owner: object) {
  const speed = useTransform(useVelocity(x, owner), (velocity: number) =>
    Math.abs(velocity),
  );
  const scaleX = useSpring(
    useTransform(speed, (value: number) => 1 + Math.min(value / 1500, 0.4)),
    { stiffness: 520, damping: 10 },
  );
  return {
    speed,
    scaleX,
    scaleY: useTransform(scaleX, (stretch: number) => 1 - (stretch - 1) * 0.5),
  };
}

// The child glass inherits these labels from the pressed control.
const glass = {
  solid: { scale: 1, backgroundColor: 'rgba(255, 255, 255, 1)' },
  lens: { scale: 1.5, backgroundColor: 'rgba(255, 255, 255, 0.06)' },
};
const settle = { type: 'spring', stiffness: 460, damping: 13 };

export default class LiquidControls extends Component {
  @tracked isOn = true;
  map = lensMap(80, 52, 26, 16, 0.3);

  slideX = useMotionValue(TRAVEL * 0.62);
  flipX = useMotionValue(FLIP);
  slide = liquid(this.slideX, this);
  flip = liquid(this.flipX, this);

  warmth = useTransform(this.slideX, [0, TRAVEL], [0, 1], { clamp: true });
  percent = useTransform(this.warmth, (warmth: number) =>
    Math.round(warmth * 100),
  );
  level = trackedValue(this, this.percent);
  fill = useTransform(this.slideX, (x: number) => x + 20);
  // The lamp behind the panel warms up from cool blue to amber.
  core = useTransform(
    this.warmth,
    [0, 0.5, 1],
    ['#5ec8ff', '#ff5a8a', '#ffd166'],
  );
  halo = useTransform(
    this.warmth,
    [0, 0.5, 1],
    ['#4a2cff', '#c2185b', '#ff5a1f'],
  );
  lamp = useMotionTemplate`radial-gradient(circle, ${this.core} 0%, ${this.halo} 42%, transparent 70%)`;
  // Moving glass bends light harder.
  refraction = useSpring(
    useTransform(
      [this.slide.speed, this.flip.speed],
      ([a, b]: number[]) => 16 + Math.min((a! + b!) / 40, 22),
    ),
    { stiffness: 300, damping: 8 },
  );

  toggle = () => {
    this.isOn = !this.isOn;
    animate(this.flipX, this.isOn ? FLIP : 0, {
      type: 'spring',
      stiffness: 380,
      damping: 24,
    });
  };

  nudge = (event: KeyboardEvent) => {
    const step = { ArrowLeft: -1, ArrowDown: -1, ArrowRight: 1, ArrowUp: 1 }[
      event.key
    ];
    if (!step) return;
    event.preventDefault();
    const next = Math.min(
      TRAVEL,
      Math.max(0, this.slideX.get() + step * TRAVEL * 0.1),
    );
    animate(this.slideX, next, { type: 'spring', stiffness: 380, damping: 24 });
  };

  <template>
    <MotionConfig @reducedMotion="user">
      <div class="ex-liquid-controls {{if canRefract 'refract'}}">
        <motion.i
          class="lamp"
          @initial={{false}}
          @animate={{hash
            opacity=(if this.isOn 1 0.12)
            scale=(if this.isOn 1 0.7)
          }}
          @transition={{hash type="spring" stiffness=120 damping=14}}
          @style={{hash background=this.lamp}}
        />

        <div class="panel">
          {{! The frost is its own layer, so the thumbs can refract what is behind them. }}
          <i class="frost" />
          <div class="row">
            <span>Lantern</span>
            <motion.button
              type="button"
              role="switch"
              aria-label="Lantern"
              aria-checked={{if this.isOn "true" "false"}}
              class="switch {{if this.isOn 'on'}}"
              @initial="solid"
              @animate="solid"
              @whileTap="lens"
              {{on "click" this.toggle}}
            >
              <i class="mark on" /><i class="mark off" />
              <motion.span class="thumb" @style={{hash x=this.flipX}}>
                <motion.i
                  @variants={{glass}}
                  @transition={{settle}}
                  @style={{hash
                    scaleX=this.flip.scaleX
                    scaleY=this.flip.scaleY
                  }}
                />
              </motion.span>
            </motion.button>
          </div>

          <div class="row">
            <span>Warmth</span>
            <output><MotionText @value={{this.percent}} />%</output>
          </div>
          <div class="slider">
            <div class="ticks" aria-hidden="true"></div>
            <div class="track"><motion.i
                @style={{hash width=this.fill}}
              /></div>
            <motion.div
              class="thumb"
              role="slider"
              tabindex="0"
              aria-label="Warmth"
              aria-valuemin="0"
              aria-valuemax="100"
              aria-valuenow={{this.level.current}}
              @drag="x"
              @dragConstraints={{hash left=0 right=TRAVEL}}
              @dragElastic={{0.06}}
              @dragMomentum={{false}}
              @initial="solid"
              @animate="solid"
              @whileTap="lens"
              @style={{hash x=this.slideX}}
              {{on "keydown" this.nudge}}
            >
              <motion.i
                @variants={{glass}}
                @transition={{settle}}
                @style={{hash
                  scaleX=this.slide.scaleX
                  scaleY=this.slide.scaleY
                }}
              />
            </motion.div>
          </div>
        </div>

        <svg width="0" height="0" aria-hidden="true">
          <filter
            id="ex-liquid-controls-lens"
            x="0"
            y="0"
            width="100%"
            height="100%"
            color-interpolation-filters="sRGB"
          >
            <feImage
              href={{this.map}}
              x="0"
              y="0"
              width="40"
              height="26"
              result="map"
            />
            <motion.feDisplacementMap
              in="SourceGraphic"
              in2="map"
              xChannelSelector="R"
              yChannelSelector="G"
              @style={{hash attrScale=this.refraction}}
            />
          </filter>
        </svg>
      </div>
    </MotionConfig>

    <style>
      .ex-liquid-controls {
        position: relative;
        width: 100%;
        height: 320px;
        border-radius: 22px;
        overflow: hidden;
        display: grid;
        place-items: center;
        background:
          radial-gradient(#ffffff14 1.5px, transparent 2px) 0 0 / 22px 22px,
          linear-gradient(150deg, #1d1030, #2a0f2e 50%, #3b1220);
      }
      .ex-liquid-controls .lamp {
        position: absolute;
        width: 420px;
        height: 420px;
        left: calc(50% - 150px);
        top: calc(50% - 250px);
        border-radius: 50%;
      }
      .ex-liquid-controls .panel {
        position: relative;
        width: 300px;
        padding: 20px 22px 26px;
        color: #fff;
      }
      .ex-liquid-controls .frost {
        position: absolute;
        inset: 0;
        border-radius: 30px;
        background: rgba(255, 255, 255, 0.1);
        backdrop-filter: blur(18px) saturate(1.7);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.22),
          inset 0 1.5px 1px rgba(255, 255, 255, 0.55),
          inset 0 -10px 16px -10px rgba(255, 255, 255, 0.25),
          0 24px 50px -20px rgba(0, 0, 0, 0.6);
      }
      .ex-liquid-controls .row {
        position: relative;
        display: flex;
        align-items: center;
        justify-content: space-between;
        height: 34px;
        font-size: 15px;
        font-weight: 650;
      }
      .ex-liquid-controls .row + .row {
        margin-top: 22px;
      }
      .ex-liquid-controls output {
        font-variant-numeric: tabular-nums;
        opacity: 0.75;
      }
      .ex-liquid-controls .switch {
        position: relative;
        width: 70px;
        height: 32px;
        padding: 0;
        border: 0;
        border-radius: 16px;
        cursor: pointer;
        background: rgba(20, 10, 30, 0.35);
        box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.4);
        transition: background-color 0.3s;
      }
      .ex-liquid-controls .switch.on {
        background: #ff5a1f;
      }
      .ex-liquid-controls .switch:focus-visible,
      .ex-liquid-controls .slider .thumb:focus-visible {
        outline: 2px solid #fff;
        outline-offset: 3px;
      }
      .ex-liquid-controls .thumb {
        position: absolute;
        left: 3px;
        top: 3px;
        width: 40px;
        height: 26px;
        border-radius: 13px;
      }
      .ex-liquid-controls .slider {
        position: relative;
        height: 26px;
        margin-top: 8px;
      }
      .ex-liquid-controls .slider .thumb {
        left: 0;
        top: 0;
        cursor: grab;
        touch-action: none;
      }
      .ex-liquid-controls .slider .thumb:active {
        cursor: grabbing;
      }
      .ex-liquid-controls .track {
        position: absolute;
        left: 0;
        right: 0;
        top: 9px;
        height: 8px;
        border-radius: 4px;
        overflow: hidden;
        background: rgba(20, 10, 30, 0.35);
        box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.4);
      }
      .ex-liquid-controls .track i {
        display: block;
        height: 100%;
        background: linear-gradient(90deg, #ffb224, #ff5a1f, #ff2e63) 0 0 /
          256px 100%;
      }
      .ex-liquid-controls .mark {
        position: absolute;
        top: 10px;
        left: 16px;
        width: 2px;
        height: 12px;
        border-radius: 1px;
        background: #fff;
        opacity: 0.85;
      }
      .ex-liquid-controls .mark.off {
        left: auto;
        right: 12px;
        width: 12px;
        border-radius: 50%;
        background: none;
        box-shadow: inset 0 0 0 2px #fff;
        opacity: 0.5;
      }
      .ex-liquid-controls .ticks {
        position: absolute;
        left: 9px;
        top: 20px;
        width: 238px;
        height: 4px;
        background: radial-gradient(
            circle,
            rgba(255, 255, 255, 0.5) 1.2px,
            transparent 1.7px
          )
          0 0 / 21.6px 4px repeat-x;
      }
      .ex-liquid-controls .thumb i {
        position: absolute;
        inset: 0;
        border-radius: inherit;
        backdrop-filter: blur(1.5px) saturate(1.4);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.6),
          inset 0 1.5px 1.5px rgba(255, 255, 255, 0.95),
          inset 0 -4px 6px -3px rgba(255, 255, 255, 0.6),
          0 3px 10px rgba(0, 0, 0, 0.35);
      }
      .ex-liquid-controls.refract .thumb i {
        backdrop-filter: url(#ex-liquid-controls-lens) saturate(1.4);
      }
    </style>
  </template>
}

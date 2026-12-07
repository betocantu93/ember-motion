// Liquid lens. A canvas paints a displacement map (red = x shift, green = y
// shift) that an SVG filter uses to bend the backdrop: `backdrop-filter:
// url(#…)`. Drag velocity stretches the glass and deepens the refraction.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  MotionConfig,
  createRef,
  useMotionTemplate,
  useMotionValue,
  useSpring,
  useTransform,
  useVelocity,
} from 'ember-motion';

const SIZE = 148;
// A mosaic to look at: each tile is a quarter circle in a random corner.
const tiles = Array.from({ length: 176 }, (_, index) => ({
  label: String(index + 1).padStart(3, '0'),
  look: `tone-${(index * 7 + (index >> 2)) % 5} turn-${(index * 5 + (index >> 3)) % 4}`,
}));

// Refraction through backdrop-filter only renders in Chromium; others get blur.
const canRefract = Boolean(
  (
    navigator as { userAgentData?: { brands: { brand: string }[] } }
  ).userAgentData?.brands.some(({ brand }) => brand === 'Chromium'),
);

// Each pixel says how far to look for its colour. `zoom` pulls the whole
// lens toward its centre (magnifying); the bezel bends the rim much harder.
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
      // Vector from the nearest point of the shape's spine to this pixel.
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

export default class LiquidLens extends Component {
  stage = createRef();
  map = lensMap(SIZE, SIZE, SIZE / 2, 26, 0.75);

  x = useMotionValue(0);
  y = useMotionValue(0);
  velocity = [useVelocity(this.x, this), useVelocity(this.y, this)];
  speed = useTransform(this.velocity, ([x, y]: number[]) => Math.hypot(x!, y!));

  // Stretch along the direction of travel and squash across it. Loose springs
  // overshoot when the lens stops, so it jiggles before it settles.
  heading = 0;
  stretch = useSpring(
    useTransform(
      this.speed,
      (speed: number) => 1 + Math.min(speed / 2600, 0.3),
    ),
    { stiffness: 480, damping: 11, mass: 0.7 },
  );
  squish = useTransform(() => {
    const [x, y] = this.velocity.map((velocity) => velocity.get()) as [
      number,
      number,
    ];
    if (Math.hypot(x, y) > 40) this.heading = Math.atan2(y, x);
    const along = this.stretch.get();
    const across = 2 - along;
    const cos = Math.cos(this.heading);
    const sin = Math.sin(this.heading);
    const skew = (along - across) * sin * cos;
    return `matrix(${along * cos * cos + across * sin * sin}, ${skew}, ${skew}, ${along * sin * sin + across * cos * cos}, 0, 0)`;
  });
  refraction = useSpring(
    useTransform(this.speed, (speed: number) => 76 + Math.min(speed / 22, 50)),
    { stiffness: 300, damping: 9 },
  );

  // The specular highlight sits wherever the pointer is over the glass.
  lightX = useSpring(40, { stiffness: 200, damping: 20 });
  lightY = useSpring(30, { stiffness: 200, damping: 20 });
  highlight = useMotionTemplate`radial-gradient(circle at ${this.lightX}px ${this.lightY}px, rgba(255,255,255,0.5), rgba(255,255,255,0) 50%)`;

  light = (event: PointerEvent) => {
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    this.lightX.set(event.clientX - box.left);
    this.lightY.set(event.clientY - box.top);
  };

  <template>
    <MotionConfig @reducedMotion="user">
      <div class="ex-lens {{if canRefract 'refract'}}" {{this.stage}}>
        <div class="scene" aria-hidden="true">
          {{#each tiles as |tile|}}
            <i class={{tile.look}}>{{tile.label}}</i>
          {{/each}}
        </div>

        <motion.div
          class="handle"
          role="img"
          aria-label="Draggable glass lens"
          @drag={{true}}
          @dragConstraints={{this.stage}}
          @dragElastic={{0.25}}
          @dragTransition={{hash
            bounceStiffness=260
            bounceDamping=14
            power=0.25
          }}
          @whileTap={{hash scale=1.12}}
          @transition={{hash type="spring" stiffness=380 damping=12}}
          @style={{hash x=this.x y=this.y}}
          {{on "pointermove" this.light}}
        >
          <motion.div class="glass" @style={{hash transform=this.squish}}>
            <motion.i class="shine" @style={{hash background=this.highlight}} />
          </motion.div>
        </motion.div>

        <svg width="0" height="0" aria-hidden="true">
          <filter
            id="ex-lens-refraction"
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
              width={{SIZE}}
              height={{SIZE}}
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
      .ex-lens {
        position: relative;
        width: 100%;
        height: 380px;
        border-radius: 22px;
        overflow: hidden;
      }
      .ex-lens .scene {
        position: absolute;
        inset: -22px;
        overflow: hidden;
        display: grid;
        grid-template-columns: repeat(auto-fill, 44px);
        grid-auto-rows: 44px;
        justify-content: center;
        align-content: center;
        background: #1c1220;
      }
      .ex-lens .scene i {
        position: relative;
        isolation: isolate;
        overflow: hidden;
        background: var(--a);
        color: rgba(255, 255, 255, 0.85);
        font: 700 7px/1 var(--vp-font-family-mono);
        padding: 4px;
      }
      .ex-lens .scene i::before {
        content: "";
        position: absolute;
        z-index: -1;
        width: 200%;
        height: 200%;
        left: 0;
        top: 0;
        border-radius: 50%;
        background: var(--b);
      }
      .ex-lens .turn-1::before {
        left: -100%;
      }
      .ex-lens .turn-2::before {
        top: -100%;
      }
      .ex-lens .turn-3::before {
        left: -100%;
        top: -100%;
      }
      .ex-lens .tone-0 {
        --a: #ffb224;
        --b: #ff5a1f;
      }
      .ex-lens .tone-1 {
        --a: #ff2e63;
        --b: #ffb224;
      }
      .ex-lens .tone-2 {
        --a: #2b1a3a;
        --b: #ff5a1f;
      }
      .ex-lens .tone-3 {
        --a: #ff5a1f;
        --b: #7a2cff;
      }
      .ex-lens .tone-4 {
        --a: #ffe9c7;
        --b: #ff2e63;
      }
      .ex-lens .handle {
        position: absolute;
        left: calc(50% - 74px);
        top: calc(50% - 74px);
        width: 148px;
        height: 148px;
        border-radius: 50%;
        cursor: grab;
        touch-action: none;
      }
      .ex-lens .handle:active {
        cursor: grabbing;
      }
      .ex-lens .glass,
      .ex-lens .shine {
        position: absolute;
        inset: 0;
        border-radius: 50%;
      }
      .ex-lens .glass {
        backdrop-filter: blur(3px) brightness(1.06);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.4),
          inset 0 2px 2px rgba(255, 255, 255, 0.85),
          inset 0 -6px 10px -6px rgba(255, 255, 255, 0.55),
          inset 0 0 22px rgba(255, 255, 255, 0.12),
          0 22px 40px -14px rgba(40, 0, 30, 0.6),
          0 3px 8px rgba(40, 0, 30, 0.25);
      }
      .ex-lens.refract .glass {
        backdrop-filter: url(#ex-lens-refraction) blur(0.6px) brightness(1.06);
      }
      .ex-lens .shine {
        mix-blend-mode: soft-light;
        pointer-events: none;
      }
    </style>
  </template>
}

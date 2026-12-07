// Gooey glass actions. The blobs are SVG circles fused by a "goo" filter
// (blur, then an alpha threshold). That fused shape is used twice: as the
// mask of a backdrop-filter layer (the glass) and to draw the rim light.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  MotionConfig,
  useMotionValue,
  useSpring,
  useTransform,
} from 'ember-motion';

const WIDTH = 420;
const HEIGHT = 320;
const HOME = { x: WIDTH / 2, y: HEIGHT - 58 };

class Bubble {
  // Offset from the main button, and a 0 to 1 "how far out am I" progress.
  x = useMotionValue(0);
  y = useMotionValue(0);
  swell = useSpring(1, { stiffness: 420, damping: 12 });
  cx = useTransform(this.x, (x: number) => HOME.x + x);
  cy = useTransform(this.y, (y: number) => HOME.y + y);
  progress = useTransform(this.y, (y: number) => Math.min(1, Math.abs(y) / 60));
  // Droplets start small inside the parent and fill out as they break free.
  radius = useTransform(
    [this.progress, this.swell],
    ([p, swell]: number[]) => (18 + 14 * p!) * swell!,
  );
  scale = useTransform(this.progress, [0.4, 1], [0.4, 1]);

  constructor(
    public id: string,
    public label: string,
    public icon: string,
    public angle: number,
  ) {}

  moveTo(distance: number, delay: number) {
    const radians = (this.angle * Math.PI) / 180;
    const spring = {
      type: 'spring',
      stiffness: 230,
      damping: distance ? 15 : 24,
      delay,
    } as const;
    animate(this.x, Math.cos(radians) * distance, spring);
    animate(this.y, Math.sin(radians) * distance, spring);
  }
}

export default class GooeyActions extends Component {
  @tracked isOpen = false;

  bubbles = [
    new Bubble(
      'photo',
      'Photo',
      'M4 8h3l1.5-2h7L17 8h3v11H4zM12 16.5a3.2 3.2 0 1 0 0-6.4 3.2 3.2 0 0 0 0 6.4z',
      -150,
    ),
    new Bubble('note', 'Note', 'M5 19l1-4L16 5l3 3L9 18zM14 7l3 3', -110),
    new Bubble(
      'voice',
      'Voice',
      'M12 4v9M12 4a3 3 0 0 0-3 3v4a3 3 0 0 0 6 0V7a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v3',
      -70,
    ),
    new Bubble(
      'place',
      'Place',
      'M12 20s6-5.5 6-10a6 6 0 0 0-12 0c0 4.500 6 10 6 10zM12 12a2 2 0 1 0 0-4 2 2 0 0 0 0 4z',
      -30,
    ),
  ];
  // The parent blob gulps as droplets leave and return.
  parent = useSpring(36, { stiffness: 300, damping: 9 });

  toggle = () => {
    this.isOpen = !this.isOpen;
    this.bubbles.forEach((bubble, index) => {
      const order = this.isOpen ? index : this.bubbles.length - 1 - index;
      bubble.moveTo(this.isOpen ? 124 : 0, order * 0.06);
    });
    this.parent.jump(this.isOpen ? 28 : 43);
    this.parent.set(36);
  };

  swell = (bubble: Bubble, amount: number) => bubble.swell.set(amount);

  <template>
    <MotionConfig @reducedMotion="user">
      <div class="ex-gooey">
        <div class="art" aria-hidden="true"><i /></div>

        <div class="field">
          <div class="glass" />
          <svg
            class="rim"
            viewBox="0 0 {{WIDTH}} {{HEIGHT}}"
            aria-hidden="true"
          >
            <defs>
              <filter
                id="ex-gooey-goo"
                x="-10%"
                y="-10%"
                width="120%"
                height="120%"
              >
                <feGaussianBlur in="SourceGraphic" stdDeviation="11" />
                <feColorMatrix
                  values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 24 -11"
                  result="goo"
                />
              </filter>
              <filter
                id="ex-gooey-rim"
                x="-10%"
                y="-10%"
                width="120%"
                height="130%"
              >
                <feGaussianBlur in="SourceGraphic" stdDeviation="11" />
                <feColorMatrix
                  values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 24 -11"
                  result="goo"
                />
                <feGaussianBlur in="goo" stdDeviation="3" result="dome" />
                <feSpecularLighting
                  in="dome"
                  surfaceScale="7"
                  specularConstant="1.1"
                  specularExponent="26"
                  lighting-color="#fff"
                  result="light"
                >
                  <feDistantLight azimuth="235" elevation="48" />
                </feSpecularLighting>
                <feComposite
                  in="light"
                  in2="goo"
                  operator="in"
                  result="gloss"
                />
                <feMorphology
                  in="goo"
                  operator="erode"
                  radius="1.2"
                  result="inner"
                />
                <feComposite
                  in="goo"
                  in2="inner"
                  operator="out"
                  result="edge"
                />
                <feDropShadow
                  in="goo"
                  dy="8"
                  stdDeviation="7"
                  flood-color="#1a0420"
                  flood-opacity="0.55"
                  result="lifted"
                />
                <feComposite
                  in="lifted"
                  in2="goo"
                  operator="out"
                  result="shadow"
                />
                <feMerge><feMergeNode in="shadow" /><feMergeNode
                    in="gloss"
                  /><feMergeNode in="edge" /></feMerge>
              </filter>
              <g id="ex-gooey-blobs">
                <motion.circle
                  cx={{HOME.x}}
                  cy={{HOME.y}}
                  @style={{hash r=this.parent}}
                />
                {{#each this.bubbles key="id" as |bubble|}}
                  <motion.circle
                    @style={{hash cx=bubble.cx cy=bubble.cy r=bubble.radius}}
                  />
                {{/each}}
              </g>
              <mask
                id="ex-gooey-mask"
                maskUnits="userSpaceOnUse"
                x="0"
                y="0"
                width={{WIDTH}}
                height={{HEIGHT}}
              >
                <use href="#ex-gooey-blobs" filter="url(#ex-gooey-goo)" />
              </mask>
            </defs>
            <use href="#ex-gooey-blobs" filter="url(#ex-gooey-rim)" />
          </svg>

          {{#each this.bubbles key="id" as |bubble|}}
            <motion.button
              type="button"
              class="action"
              aria-label={{bubble.label}}
              tabindex={{if this.isOpen "0" "-1"}}
              @whileTap={{hash scale=0.86}}
              @style={{hash
                x=bubble.x
                y=bubble.y
                scale=bubble.scale
                opacity=bubble.progress
              }}
              {{on "pointerenter" (fn this.swell bubble 1.22)}}
              {{on "pointerleave" (fn this.swell bubble 1)}}
              {{on "click" this.toggle}}
            >
              <svg viewBox="0 0 24 24" aria-hidden="true"><path
                  d={{bubble.icon}}
                /></svg>
            </motion.button>
          {{/each}}

          <motion.button
            type="button"
            class="main"
            aria-label={{if this.isOpen "Close actions" "Open actions"}}
            aria-expanded={{if this.isOpen "true" "false"}}
            @animate={{hash rotate=(if this.isOpen 135 0)}}
            @whileTap={{hash scale=0.86}}
            @transition={{hash type="spring" stiffness=300 damping=14}}
            {{on "click" this.toggle}}
          >
            <svg viewBox="0 0 24 24" aria-hidden="true"><path
                d="M12 5v14M5 12h14"
              /></svg>
          </motion.button>
        </div>
      </div>
    </MotionConfig>

    <style>
      .ex-gooey {
        position: relative;
        width: 100%;
        height: 360px;
        border-radius: 22px;
        overflow: hidden;
      }
      .ex-gooey .art {
        position: absolute;
        inset: 0;
        overflow: hidden;
        background: #2a0f3d;
      }
      .ex-gooey .art i {
        position: absolute;
        inset: -60% -30%;
        rotate: 24deg;
        animation: ex-gooey-flow 14s linear infinite;
        background: repeating-linear-gradient(
          90deg,
          #ffb224 0 34px,
          #ff5a1f 34px 68px,
          #ff2e63 68px 102px,
          #7a2cff 102px 136px,
          #2a0f3d 136px 240px
        );
      }
      @keyframes ex-gooey-flow {
        to {
          translate: 220px 98px;
        }
      }
      .ex-gooey .field {
        position: absolute;
        left: calc(50% - 210px);
        bottom: 0;
        width: 420px;
        height: 320px;
      }
      .ex-gooey .glass,
      .ex-gooey .rim {
        position: absolute;
        inset: 0;
        width: 100%;
        height: 100%;
        pointer-events: none;
      }
      .ex-gooey .glass {
        background: rgba(255, 255, 255, 0.16);
        backdrop-filter: blur(5px) saturate(1.8) brightness(1.1);
        mask: url(#ex-gooey-mask);
      }
      .ex-gooey button {
        position: absolute;
        left: calc(50% - 28px);
        bottom: 30px;
        width: 56px;
        height: 56px;
        padding: 0;
        border: 0;
        border-radius: 50%;
        background: none;
        color: #fff;
        cursor: pointer;
        display: grid;
        place-items: center;
      }
      .ex-gooey button:focus-visible {
        outline: 2px solid #fff;
        outline-offset: 2px;
      }
      .ex-gooey button svg {
        width: 24px;
        height: 24px;
        fill: none;
        stroke: currentColor;
        stroke-width: 1.9;
        stroke-linecap: round;
        stroke-linejoin: round;
        filter: drop-shadow(0 1px 2px rgba(60, 0, 30, 0.5));
      }
      .ex-gooey .main svg {
        width: 26px;
        height: 26px;
        stroke-width: 2.2;
      }
    </style>
  </template>
}

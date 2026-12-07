// Glass tab bar. The droplet has a shared `@layoutId`, so it glides between
// tabs; its measured velocity stretches it, and a loose spring lets it wobble
// to rest. An SVG displacement filter bends whatever is under the droplet.
// Scrolling the feed down shrinks the bar with a layout animation.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  AnimatePresence,
  MotionConfig,
  createRef,
  useAnimationFrame,
  useMotionValue,
  useMotionValueEvent,
  useScroll,
  useSpring,
  useTransform,
  useVelocity,
} from 'ember-motion';

const tabs = [
  {
    id: 'home',
    label: 'Home',
    title: 'Good evening',
    icon: 'M4 11.5 12 4l8 7.5V19a1 1 0 0 1-1 1h-4.500v-5.500h-5V20H5a1 1 0 0 1-1-1z',
    cards: [
      'Sunset run',
      'Slow radio',
      'Clay studio',
      'Night market',
      'Tide tables',
      'Paper kites',
      'Long exposure',
    ],
  },
  {
    id: 'explore',
    label: 'Explore',
    title: 'Near you',
    icon: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zm3.500-12.500-2 5-5 2 2-5z',
    cards: [
      'Harbour walk',
      'Open studios',
      'Rooftop cinema',
      'Noodle alley',
      'Vinyl fair',
      'Tram line 9',
      'Glasshouse',
    ],
  },
  {
    id: 'saved',
    label: 'Saved',
    title: 'Saved for later',
    icon: 'M7 4h10a1 1 0 0 1 1 1v15l-6-4.200L6 20V5a1 1 0 0 1 1-1z',
    cards: [
      'Lemon tart',
      'Synth basics',
      'Alpine huts',
      'Type specimens',
      'Kiln notes',
      'Moss garden',
      'Zine swap',
    ],
  },
  {
    id: 'you',
    label: 'You',
    title: 'Your week',
    icon: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zm-7.500 8a7.500 7.500 0 0 1 15 0',
    cards: [
      '42 km moved',
      'Five day streak',
      'Top genre: dub',
      '9 new places',
      'Early bird',
      'Night owl',
      'Shared 12',
    ],
  },
];

// Refraction through backdrop-filter only renders in Chromium; others get blur.
const canRefract = Boolean(
  (
    navigator as { userAgentData?: { brands: { brand: string }[] } }
  ).userAgentData?.brands.some(({ brand }) => brand === 'Chromium'),
);

// A displacement map for a pill-shaped lens: red = x shift, green = y shift.
// `zoom` magnifies the middle; the bezel bends the rim much harder.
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

// One lens per droplet size: the expanded bar's, and the compact bar's.
const lenses = [
  {
    id: 'ex-glass-tabs-lens',
    width: 66,
    height: 52,
    map: lensMap(132, 104, 52, 18, 0.6),
  },
  {
    id: 'ex-glass-tabs-lens-compact',
    width: 46,
    height: 40,
    map: lensMap(92, 80, 40, 14, 0.55),
  },
];

const glide = { type: 'spring', stiffness: 420, damping: 30 };
const wobble = { type: 'spring', stiffness: 500, damping: 11 };
const tone = (index: number, offset: number) =>
  `tone-${(index + offset * 2) % 6}`;

export default class GlassTabBar extends Component {
  @tracked index = 0;
  @tracked direction = 1;
  @tracked isCompact = false;
  @tracked isPressed = false;

  scroller = createRef();
  droplet = createRef();

  // Follow the droplet across the screen, and stretch it by how fast it moves.
  dropletX = useMotionValue(0);
  speed = useTransform(useVelocity(this.dropletX, this), (velocity: number) =>
    Math.abs(velocity),
  );
  stretch = useSpring(
    useTransform(
      this.speed,
      (speed: number) => 1 + Math.min(speed / 1500, 0.38),
    ),
    { stiffness: 600, damping: 11 },
  );
  squash = useTransform(
    this.stretch,
    (stretch: number) => 1 - (stretch - 1) * 0.45,
  );

  scrollY = useScroll(this, { container: this.scroller }).scrollY;

  constructor(owner: unknown, args: object) {
    super(owner, args);
    useAnimationFrame(this, () => {
      const element = this.droplet.current;
      if (!element) return;
      const { left } = element.getBoundingClientRect();
      if (this.dropletX.get()) this.dropletX.set(left);
      else this.dropletX.jump(left);
    });
    // Scrolling down gets the bar out of the way; scrolling up brings it back.
    useMotionValueEvent(this, this.scrollY, 'change', (latest: number) => {
      const delta = latest - (this.scrollY.getPrevious() ?? 0);
      if (delta > 2 && latest > 30 && !this.isCompact) this.isCompact = true;
      if (delta < -2 && this.isCompact) this.isCompact = false;
    });
  }

  get tab() {
    return tabs[this.index]!;
  }

  isActive = (index: number) => index === this.index;
  press = () => (this.isPressed = true);
  release = () => (this.isPressed = false);
  scrollToTop = () => this.scroller.current?.scrollTo(0, 0);

  select = (index: number) => {
    if (index === this.index) return;
    this.direction = index > this.index ? 1 : -1;
    this.index = index;
  };

  page = {
    enter: (direction: number) => ({ x: direction * 60, opacity: 0 }),
    center: { x: 0, opacity: 1 },
    exit: (direction: number) => ({ x: direction * -60, opacity: 0 }),
  };

  <template>
    <MotionConfig @reducedMotion="user">
      <div
        class="ex-glass-tabs {{if canRefract 'refract'}}"
        {{on "pointerup" this.release}}
        {{on "pointerleave" this.release}}
      >
        <div class="scroller" {{this.scroller}}>
          <AnimatePresence
            @mode="wait"
            @custom={{this.direction}}
            @initial={{false}}
            @onExitComplete={{this.scrollToTop}}
          >
            {{#each (array this.tab) key="id" as |tab|}}
              <motion.section
                class="page"
                @custom={{this.direction}}
                @variants={{this.page}}
                @initial="enter"
                @animate="center"
                @exit="exit"
                @transition={{hash duration=0.16}}
              >
                <h3>{{tab.title}}</h3>
                <div class="cards">
                  {{#each tab.cards as |card i|}}
                    <article class={{tone i this.index}}><b
                      >{{card}}</b></article>
                  {{/each}}
                </div>
              </motion.section>
            {{/each}}
          </AnimatePresence>
        </div>

        <div class="dock">
          <motion.div
            class="bar {{if this.isCompact 'compact'}}"
            role="tablist"
            @layout={{true}}
            @style={{hash borderRadius=32}}
            @transition={{glide}}
            {{on "pointerdown" this.press}}
          >
            {{! The frosted layer is a sibling of the tabs, so the droplet can refract it too. }}
            <motion.i
              class="frost"
              @layout={{true}}
              @style={{hash borderRadius=32}}
              @transition={{glide}}
            />
            {{#each tabs key="id" as |tab i|}}
              <motion.button
                type="button"
                role="tab"
                aria-label={{tab.label}}
                aria-selected={{if (this.isActive i) "true" "false"}}
                class={{if (this.isActive i) "active"}}
                @layout={{true}}
                @transition={{glide}}
                {{on "pointerdown" (fn this.select i)}}
                {{on "click" (fn this.select i)}}
              >
                <motion.svg
                  viewBox="0 0 24 24"
                  aria-hidden="true"
                  @layout={{true}}
                  @transition={{glide}}
                >
                  <path d={{tab.icon}} />
                </motion.svg>
                {{#unless this.isCompact}}
                  <motion.span
                    @layout={{true}}
                    @initial={{hash opacity=0}}
                    @animate={{hash opacity=1}}
                    @transition={{glide}}
                  >
                    {{tab.label}}
                  </motion.span>
                {{/unless}}
                {{#if (this.isActive i)}}
                  <motion.span
                    class="droplet"
                    @layoutId="ex-glass-tabs-droplet"
                    @style={{hash borderRadius=26}}
                    @transition={{glide}}
                    {{this.droplet}}
                  >
                    <motion.i
                      @animate={{hash scale=(if this.isPressed 1.24 1)}}
                      @transition={{wobble}}
                      @style={{hash scaleX=this.stretch scaleY=this.squash}}
                    />
                  </motion.span>
                {{/if}}
              </motion.button>
            {{/each}}
          </motion.div>
        </div>

        <svg width="0" height="0" aria-hidden="true">
          {{#each lenses key="id" as |lens|}}
            <filter
              id={{lens.id}}
              x="0"
              y="0"
              width="100%"
              height="100%"
              color-interpolation-filters="sRGB"
            >
              <feImage
                href={{lens.map}}
                x="0"
                y="0"
                width={{lens.width}}
                height={{lens.height}}
                result="map"
              />
              <motion.feDisplacementMap
                in="SourceGraphic"
                in2="map"
                xChannelSelector="R"
                yChannelSelector="G"
                @initial={{false}}
                @animate={{hash attrScale=(if this.isPressed 22 12)}}
                @transition={{wobble}}
              />
            </filter>
          {{/each}}
        </svg>
      </div>
    </MotionConfig>

    <style>
      .ex-glass-tabs {
        --ink: #2b1a12;
        position: relative;
        width: 320px;
        height: 540px;
        border-radius: 44px;
        overflow: hidden;
        background: #fffaf4;
        border: 6px solid #1c1614;
        box-shadow: 0 30px 60px -30px rgba(60, 20, 0, 0.6);
      }
      :root.dark .ex-glass-tabs {
        --ink: #fff;
        background: #151110;
        border-color: #3a302c;
      }
      .ex-glass-tabs .scroller {
        position: absolute;
        inset: 0;
        overflow: hidden auto;
        scrollbar-width: none;
      }
      .ex-glass-tabs .page {
        padding: 26px 16px 110px;
      }
      .ex-glass-tabs h3 {
        margin: 0 4px 16px;
        font-size: 28px;
        font-weight: 800;
        letter-spacing: -0.03em;
        color: var(--ink);
      }
      .ex-glass-tabs .cards {
        display: grid;
        grid-template-columns: 1fr 1fr;
        gap: 12px;
      }
      .ex-glass-tabs article {
        position: relative;
        height: 128px;
        padding: 14px;
        border-radius: 22px;
        overflow: hidden;
        display: flex;
        align-items: flex-end;
        color: #fff;
        background: linear-gradient(140deg, var(--a), var(--b));
      }
      .ex-glass-tabs article:first-child {
        grid-column: span 2;
        height: 168px;
      }
      .ex-glass-tabs article::before,
      .ex-glass-tabs article::after {
        content: "";
        position: absolute;
        border-radius: 50%;
      }
      .ex-glass-tabs article::before {
        width: 90px;
        height: 90px;
        right: -18px;
        top: -22px;
        background: rgba(255, 255, 255, 0.28);
      }
      .ex-glass-tabs article::after {
        width: 34px;
        height: 34px;
        right: 54px;
        top: 46px;
        background: var(--a);
        box-shadow: 0 0 0 5px rgba(255, 255, 255, 0.35);
      }
      .ex-glass-tabs article b {
        position: relative;
        font-size: 15px;
        font-weight: 750;
        letter-spacing: -0.01em;
        line-height: 1.15;
      }
      .ex-glass-tabs .tone-0 {
        --a: #ffb224;
        --b: #ff5a1f;
      }
      .ex-glass-tabs .tone-1 {
        --a: #ff2e63;
        --b: #7a2cff;
      }
      .ex-glass-tabs .tone-2 {
        --a: #22d3ee;
        --b: #3b5bff;
      }
      .ex-glass-tabs .tone-3 {
        --a: #ff7a59;
        --b: #ff2e63;
      }
      .ex-glass-tabs .tone-4 {
        --a: #34d399;
        --b: #0e8fa5;
      }
      .ex-glass-tabs .tone-5 {
        --a: #f472b6;
        --b: #fb923c;
      }

      .ex-glass-tabs .dock {
        position: absolute;
        left: 0;
        right: 0;
        bottom: 14px;
        display: flex;
        justify-content: center;
        pointer-events: none;
      }
      .ex-glass-tabs .bar {
        position: relative;
        display: flex;
        gap: 2px;
        padding: 5px;
        pointer-events: auto;
      }
      .ex-glass-tabs .frost {
        position: absolute;
        inset: 0;
        background: rgba(255, 255, 255, 0.32);
        backdrop-filter: blur(9px) saturate(1.9);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.5),
          inset 0 1.5px 1px rgba(255, 255, 255, 0.9),
          inset 0 -6px 10px -6px rgba(255, 255, 255, 0.6),
          0 14px 30px -10px rgba(40, 10, 0, 0.45),
          0 1px 3px rgba(40, 10, 0, 0.2);
      }
      :root.dark .ex-glass-tabs .frost {
        background: rgba(30, 22, 20, 0.38);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.16),
          inset 0 1.5px 1px rgba(255, 255, 255, 0.35),
          0 14px 30px -10px #000;
      }
      .ex-glass-tabs button {
        position: relative;
        width: 66px;
        height: 52px;
        padding: 0;
        border: 0;
        border-radius: 26px;
        background: none;
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: center;
        gap: 3px;
        cursor: pointer;
        font: 650 10.5px/1 var(--vp-font-family-base);
        color: var(--ink);
        -webkit-tap-highlight-color: transparent;
      }
      .ex-glass-tabs .compact button {
        width: 46px;
        height: 40px;
      }
      .ex-glass-tabs button.active {
        color: #f0420b;
      }
      .ex-glass-tabs button:focus-visible {
        outline: 2px solid var(--vp-c-brand-1);
        outline-offset: 1px;
      }
      .ex-glass-tabs button svg {
        width: 22px;
        height: 22px;
        fill: none;
        stroke: currentColor;
        stroke-width: 2;
        stroke-linejoin: round;
        stroke-linecap: round;
      }
      .ex-glass-tabs .droplet,
      .ex-glass-tabs .droplet i {
        position: absolute;
        inset: 0;
        border-radius: 26px;
        pointer-events: none;
      }
      .ex-glass-tabs .droplet i {
        background: rgba(255, 255, 255, 0.16);
        backdrop-filter: blur(2px) brightness(1.06);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.55),
          inset 0 2px 2px rgba(255, 255, 255, 0.95),
          inset 0 -5px 8px -4px rgba(255, 255, 255, 0.7),
          0 4px 12px -2px rgba(40, 10, 0, 0.28);
      }
      :root.dark .ex-glass-tabs .droplet i {
        background: rgba(255, 255, 255, 0.1);
      }
      .ex-glass-tabs.refract .droplet i {
        backdrop-filter: url(#ex-glass-tabs-lens) brightness(1.06);
      }
      .ex-glass-tabs.refract .compact .droplet i {
        backdrop-filter: url(#ex-glass-tabs-lens-compact) brightness(1.06);
      }
    </style>
  </template>
}

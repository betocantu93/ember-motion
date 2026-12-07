// Swipe deck. The top card's x drives its rotation and the Keep/Skip stamps
// through useTransform. Past a threshold the card is removed, and
// AnimatePresence flings it out in the direction passed as @custom.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  AnimatePresence,
  useMotionValue,
  useTransform,
} from 'ember-motion';

interface Palette {
  name: string;
  mood: string;
  colors: string[];
}

const palettes: Palette[] = [
  {
    name: 'Campfire',
    mood: 'Warm, loud, a little smoky',
    colors: ['#ffb224', '#ff5a1f', '#ff2e63', '#3d1c12'],
  },
  {
    name: 'Tidepool',
    mood: 'Cold water and sea glass',
    colors: ['#b8f2e6', '#3ec6c0', '#1c7c8c', '#0d3b4f'],
  },
  {
    name: 'Orchid dusk',
    mood: 'The sky ten minutes after sunset',
    colors: ['#ffd1e8', '#e58fd6', '#8b5cf6', '#2a1b4d'],
  },
  {
    name: 'Matcha',
    mood: 'Quiet mornings',
    colors: ['#f1f5d8', '#c5d86d', '#7aa33a', '#2f4a1e'],
  },
  {
    name: 'Blueprint',
    mood: 'Graph paper and good ideas',
    colors: ['#e6f0ff', '#8db8ff', '#3b6ef5', '#14235e'],
  },
];

interface SwipeCardSignature {
  Args: {
    palette: Palette;
    index: number;
    onSwipe: (direction: number) => void;
  };
}

class SwipeCard extends Component<SwipeCardSignature> {
  x = useMotionValue(0);
  rotate = useTransform(this.x, [-240, 240], [-18, 18]);
  keepOpacity = useTransform(this.x, [20, 110], [0, 1]);
  skipOpacity = useTransform(this.x, [-110, -20], [1, 0]);

  // Cards further back sit lower and smaller.
  get depth() {
    const { index } = this.args;
    return { scale: 1 - index * 0.06, y: index * 16, opacity: 1 };
  }

  // Dynamic variant: receives the swipe direction from @custom.
  variants = {
    gone: (direction: number) => ({
      x: direction * 420,
      opacity: 0,
      transition: { duration: 0.35, ease: 'easeIn' },
    }),
  };

  release = (
    _event: PointerEvent,
    info: { offset: { x: number }; velocity: { x: number } },
  ) => {
    if (Math.abs(info.offset.x) > 110 || Math.abs(info.velocity.x) > 700) {
      this.args.onSwipe(Math.sign(info.offset.x));
    }
  };

  <template>
    <motion.article
      class="swatch depth-{{@index}}"
      @drag={{if @index false "x"}}
      @dragSnapToOrigin={{true}}
      @onDragEnd={{this.release}}
      @style={{hash x=this.x rotate=this.rotate}}
      @variants={{this.variants}}
      @initial={{hash scale=0.8 y=44 opacity=0}}
      @animate={{this.depth}}
      @exit="gone"
      @whileDrag={{hash cursor="grabbing"}}
      @transition={{hash type="spring" stiffness=320 damping=26}}
    >
      <div class="chips">
        {{#each @palette.colors as |color|}}
          <i style="background: {{color}}"></i>
        {{/each}}
      </div>
      <h4>{{@palette.name}}</h4>
      <p>{{@palette.mood}}</p>
      <motion.span
        class="stamp keep"
        @style={{hash opacity=this.keepOpacity}}
      >Keep</motion.span>
      <motion.span
        class="stamp skip"
        @style={{hash opacity=this.skipOpacity}}
      >Skip</motion.span>
    </motion.article>
  </template>
}

export default class SwipeDeck extends Component {
  @tracked deck = palettes;
  @tracked direction = 1;
  @tracked kept = 0;

  get visible() {
    return this.deck.slice(0, 3);
  }

  // The swiped card goes to the back of the deck, so it never runs out.
  swipe = (direction: number) => {
    const [top, ...rest] = this.deck;
    this.direction = direction;
    this.deck = [...rest, top!];
    if (direction > 0) this.kept++;
  };

  <template>
    <div class="ex-swipe">
      <div class="deck">
        <AnimatePresence @custom={{this.direction}}>
          {{#each this.visible key="name" as |palette index|}}
            <SwipeCard
              @palette={{palette}}
              @index={{index}}
              @onSwipe={{this.swipe}}
            />
          {{/each}}
        </AnimatePresence>
      </div>
      <div class="actions">
        <motion.button
          type="button"
          class="round skip"
          aria-label="Skip"
          @whileHover={{hash scale=1.1}}
          @whileTap={{hash scale=0.88}}
          {{on "click" (fn this.swipe -1)}}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true"><path
              d="M7 7l10 10M17 7L7 17"
            /></svg>
        </motion.button>
        <span class="count">{{this.kept}} kept</span>
        <motion.button
          type="button"
          class="round keep"
          aria-label="Keep"
          @whileHover={{hash scale=1.1}}
          @whileTap={{hash scale=0.88}}
          {{on "click" (fn this.swipe 1)}}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true"><path
              d="M5 12.5l4.5 4.5L19 7.5"
            /></svg>
        </motion.button>
      </div>
    </div>

    <style>
      .ex-swipe {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 44px;
      }
      .ex-swipe .deck {
        position: relative;
        width: 250px;
        height: 250px;
      }
      .ex-swipe .swatch {
        position: absolute;
        inset: 0;
        padding: 14px 14px 0;
        border-radius: 22px;
        background: var(--demo-surface, #fff);
        border: 1px solid var(--vp-c-divider);
        box-shadow:
          0 1px 2px rgba(60, 30, 10, 0.06),
          0 18px 36px -18px rgba(60, 30, 10, 0.35);
        user-select: none;
        touch-action: none;
        transform-origin: 50% 100%;
      }
      :root.dark .ex-swipe .swatch {
        background: #241f1c;
        box-shadow: 0 18px 36px -18px #000;
      }
      .ex-swipe .depth-0 {
        z-index: 3;
        cursor: grab;
      }
      .ex-swipe .depth-1 {
        z-index: 2;
      }
      .ex-swipe .depth-2 {
        z-index: 1;
      }
      .ex-swipe .chips {
        display: flex;
        height: 150px;
        border-radius: 12px;
        overflow: hidden;
      }
      .ex-swipe .chips i {
        flex: 1;
        transition: flex 0.3s;
      }
      .ex-swipe .depth-0:hover .chips i:hover {
        flex: 1.8;
      }
      .ex-swipe h4 {
        margin: 14px 4px 0;
        font-size: 17px;
        font-weight: 700;
        letter-spacing: -0.01em;
        color: var(--vp-c-text-1);
      }
      .ex-swipe p {
        margin: 2px 4px 0;
        font-size: 13px;
        line-height: 1.5;
        color: var(--vp-c-text-2);
      }
      .ex-swipe .stamp {
        position: absolute;
        top: 28px;
        padding: 2px 12px;
        border-radius: 8px;
        border: 3px solid;
        font-size: 20px;
        font-weight: 800;
        letter-spacing: 0.06em;
        text-transform: uppercase;
        background: rgba(255, 255, 255, 0.92);
        pointer-events: none;
      }
      .ex-swipe .stamp.keep {
        left: 26px;
        rotate: -12deg;
        color: #12a150;
      }
      .ex-swipe .stamp.skip {
        right: 26px;
        rotate: 12deg;
        color: #ff2e63;
      }
      .ex-swipe .actions {
        display: flex;
        align-items: center;
        gap: 20px;
      }
      .ex-swipe .count {
        min-width: 64px;
        text-align: center;
        font-size: 13px;
        font-weight: 600;
        color: var(--vp-c-text-2);
        font-variant-numeric: tabular-nums;
      }
      .ex-swipe .round {
        display: grid;
        place-items: center;
        width: 48px;
        height: 48px;
        padding: 0;
        border-radius: 50%;
        background: var(--demo-surface, #fff);
        border: 1px solid var(--vp-c-divider);
        cursor: pointer;
        box-shadow: 0 6px 16px -8px rgba(60, 30, 10, 0.4);
      }
      :root.dark .ex-swipe .round {
        background: #241f1c;
      }
      .ex-swipe .round:focus-visible {
        outline: 2px solid var(--vp-c-brand-1);
        outline-offset: 2px;
      }
      .ex-swipe .round svg {
        width: 22px;
        height: 22px;
        fill: none;
        stroke: currentColor;
        stroke-width: 2.4;
        stroke-linecap: round;
        stroke-linejoin: round;
      }
      .ex-swipe .round.keep {
        color: #12a150;
      }
      .ex-swipe .round.skip {
        color: #ff2e63;
      }
    </style>
  </template>
}

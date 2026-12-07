// The headline is split into letters, each its own motion element. The parent
// variant only staggers its children; every letter flips up in 3D on the way
// in and falls away on the way out. Below it, a typewriter driven by one number.
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { tracked } from '@glimmer/tracking';
import { array } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  AnimatePresence,
  MotionText,
  animate,
  useMotionValue,
  useTransform,
  wrap,
} from 'ember-motion';

const lines = [
  {
    head: 'Make it move.',
    sub: 'Springs, gestures and layout animations for Ember.',
  },
  {
    head: 'Feel the spark.',
    sub: 'Sixty frames a second, without a single re-render.',
  },
  {
    head: 'Ship delight.',
    sub: 'Small motions that make an interface feel alive.',
  },
];

const headline = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.04 } },
  exit: { transition: { staggerChildren: 0.015 } },
};

const letter = {
  hidden: { opacity: 0, y: '0.6em', rotateX: -90 },
  visible: {
    opacity: 1,
    y: '0em',
    rotateX: 0,
    transition: { type: 'spring', stiffness: 260, damping: 16 },
  },
  exit: {
    opacity: 0,
    y: '-0.4em',
    rotateX: 70,
    transition: { duration: 0.18 },
  },
};

export default class SplitText extends Component {
  @tracked index = 0;
  typed = useMotionValue(0, this);
  // The typewriter: how many characters of the subtitle to show.
  subtitle = useTransform(this.typed, (count: number) =>
    this.line.sub.slice(0, Math.round(count)),
  );

  constructor(owner: Owner, args: object) {
    super(owner, args);
    this.type();
  }

  get line() {
    return lines[this.index]!;
  }

  // Words stay whole so a line never breaks mid-word; a space is one more "word".
  get words() {
    return this.line.head.split(' ').map((word) => [...word]);
  }

  type() {
    this.typed.jump(0); // also stops the run in progress
    animate(this.typed, this.line.sub.length, {
      duration: 1.6,
      delay: 0.5,
      ease: 'linear',
    });
  }

  next = () => {
    this.index = wrap(0, lines.length, this.index + 1);
    this.type();
  };

  <template>
    <div class="ex-split">
      <div class="head">
        <AnimatePresence @mode="wait">
          {{#each (array this.index) key="@identity"}}
            <motion.h2
              aria-label={{this.line.head}}
              @variants={{headline}}
              @initial="hidden"
              @animate="visible"
              @exit="exit"
            >
              {{#each this.words as |word|}}
                {{! No whitespace between letters, or it would show up as gaps. }}
                <span class="word" aria-hidden="true">{{#each
                    word
                    as |character|
                  }}<motion.span
                      @variants={{letter}}
                    >{{character}}</motion.span>{{/each}}</span>
              {{/each}}
            </motion.h2>
          {{/each}}
        </AnimatePresence>
      </div>
      <p><MotionText @value={{this.subtitle}} /><i class="caret"></i></p>
      <button type="button" class="btn primary" {{on "click" this.next}}>Next
        line</button>
    </div>
    <style>
      .ex-split {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 14px;
        text-align: center;
      }
      .ex-split .head {
        min-height: 68px;
        display: grid;
        place-items: center;
        perspective: 600px;
      }
      .ex-split h2 {
        margin: 0;
        padding: 0;
        border: 0;
        font-size: clamp(34px, 8vw, 54px);
        line-height: 1.15;
        font-weight: 850;
        letter-spacing: -0.045em;
        color: var(--vp-c-text-1);
      }
      .ex-split .word {
        display: inline-block;
        white-space: nowrap;
        margin: 0 0.1em;
      }
      .ex-split .word span {
        display: inline-block;
        transform-origin: 50% 100%;
        background: var(--em-gradient);
        background-size: 100% 130%;
        -webkit-background-clip: text;
        background-clip: text;
        color: transparent;
      }
      .ex-split p {
        margin: 0;
        min-height: 22px;
        font: 500 14px/22px var(--vp-font-family-mono);
        color: var(--vp-c-text-2);
      }
      .ex-split .caret {
        display: inline-block;
        width: 2px;
        height: 16px;
        margin-left: 2px;
        vertical-align: -3px;
        background: #ff5a1f;
        animation: ex-split-blink 0.9s steps(2) infinite;
      }
      @keyframes ex-split-blink {
        50% {
          opacity: 0;
        }
      }
    </style>
  </template>
}

// The answer animates between `height: 0` and `height: "auto"`, so no
// measuring is needed. Variants stagger its lines in, and the plus icon
// rotates into a minus.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

const questions = [
  {
    id: 'engine',
    title: 'Is this the real Motion engine?',
    lines: [
      'Yes. The same engine that powers Motion for React and Vue does the animating.',
      'ember-motion adds the Ember lifecycle on top.',
    ],
  },
  {
    id: 'auto',
    title: 'Can I animate to height: auto?',
    lines: [
      'You’re looking at it.',
      'Motion measures the element and animates to the pixel value for you.',
    ],
  },
  {
    id: 'modifier',
    title: 'Do I have to use the components?',
    lines: [
      'No. Everything a motion component can do, the motion modifier can do',
      'on an element you already have.',
    ],
  },
  {
    id: 'interrupt',
    title: 'What if I click halfway through?',
    lines: [
      'Springs pick up from the current height and velocity,',
      'so interrupting never jumps. Try it: click around quickly.',
    ],
  },
];

const answer = {
  closed: {
    height: 0,
    opacity: 0,
    transition: { type: 'spring', visualDuration: 0.3, bounce: 0 },
  },
  open: {
    height: 'auto',
    opacity: 1,
    transition: {
      type: 'spring',
      visualDuration: 0.4,
      bounce: 0.15,
      delayChildren: 0.08,
      staggerChildren: 0.06,
    },
  },
};

const line = {
  closed: { opacity: 0, y: 10, filter: 'blur(4px)' },
  open: { opacity: 1, y: 0, filter: 'blur(0px)' },
};

export default class Accordion extends Component {
  @tracked openId: string | null = 'auto';

  isOpen = (id: string) => id === this.openId;
  toggle = (id: string) => (this.openId = this.openId === id ? null : id);

  <template>
    <div class="ex-accordion">
      {{#each questions key="id" as |question|}}
        <div class="item {{if (this.isOpen question.id) 'open'}}">
          <button
            type="button"
            class="question"
            aria-expanded={{if (this.isOpen question.id) "true" "false"}}
            {{on "click" (fn this.toggle question.id)}}
          >
            {{question.title}}
            <motion.svg
              viewBox="0 0 16 16"
              aria-hidden="true"
              @animate={{hash rotate=(if (this.isOpen question.id) 180 0)}}
              @transition={{hash type="spring" visualDuration=0.4 bounce=0.3}}
            >
              <path d="M3 8h10" />
              <motion.path
                d="M8 3v10"
                @animate={{hash scaleY=(if (this.isOpen question.id) 0 1)}}
              />
            </motion.svg>
          </button>
          <AnimatePresence @initial={{false}}>
            {{#if (this.isOpen question.id)}}
              <motion.div
                class="answer"
                @variants={{answer}}
                @initial="closed"
                @animate="open"
                @exit="closed"
              >
                <div class="lines">
                  {{#each question.lines as |text|}}
                    <motion.p @variants={{line}}>{{text}}</motion.p>
                  {{/each}}
                </div>
              </motion.div>
            {{/if}}
          </AnimatePresence>
        </div>
      {{/each}}

      <style>
        .ex-accordion {
          width: min(100%, 440px);
          height: 330px;
          display: flex;
          flex-direction: column;
          gap: 8px;
        }
        .ex-accordion .item {
          border-radius: 16px;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: 0 1px 2px rgba(60, 30, 10, 0.06);
          transition:
            border-color 0.3s,
            box-shadow 0.3s;
        }
        .ex-accordion .item.open {
          border-color: rgba(var(--em-glow), 0.55);
          box-shadow: 0 10px 28px -14px rgba(var(--em-glow), 0.6);
        }
        .ex-accordion .question {
          width: 100%;
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 12px;
          padding: 14px 16px 14px 18px;
          border: 0;
          border-radius: 16px;
          background: none;
          cursor: pointer;
          text-align: left;
          font: 620 14px/1.4 var(--vp-font-family-base);
          color: var(--vp-c-text-1);
        }
        .ex-accordion .question:focus-visible {
          outline: 2px solid var(--vp-c-brand-1);
          outline-offset: -2px;
        }
        .ex-accordion svg {
          flex: none;
          width: 16px;
          height: 16px;
          padding: 5px;
          border-radius: 50%;
          fill: none;
          stroke: var(--vp-c-brand-1);
          stroke-width: 2;
          stroke-linecap: round;
          background: var(--vp-c-brand-soft);
        }
        .ex-accordion .answer {
          overflow: hidden;
        }
        .ex-accordion .lines {
          padding: 0 18px 16px;
        }
        .ex-accordion p {
          margin: 0;
          font-size: 13.5px;
          line-height: 1.6;
          color: var(--vp-c-text-2);
        }
      </style>
    </div>
  </template>
}

// Each toast's `@animate` target comes from its place in the stack: collapsed,
// older toasts tuck behind the newest; hover the stack and they fan out.
// Swipe a toast sideways (or hit ×) and AnimatePresence throws it off-stage.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

interface Toast {
  id: number;
  tone: 'good' | 'info' | 'warn';
  title: string;
  text: string;
}

const samples: Omit<Toast, 'id'>[] = [
  {
    tone: 'good',
    title: 'Deploy finished',
    text: 'v2.4.0 is live in production.',
  },
  {
    tone: 'info',
    title: 'New comment',
    text: 'Mara replied to “Spring presets”.',
  },
  { tone: 'warn', title: 'Build is slow', text: 'The last run took 4m 12s.' },
  {
    tone: 'good',
    title: 'Invite accepted',
    text: 'Oskar joined the workspace.',
  },
  { tone: 'info', title: 'Export ready', text: 'report-march.csv · 48 KB' },
];

const HEIGHT = 64;
const GAP = 10;
let nextId = 0;
const create = (): Toast => ({
  id: nextId,
  ...samples[nextId++ % samples.length]!,
});

export default class ToastStack extends Component {
  // Newest first.
  @tracked toasts: Toast[] = [create(), create(), create()].reverse();
  @tracked isExpanded = false;
  @tracked swipe = 0;

  add = () => (this.toasts = [create(), ...this.toasts].slice(0, 5));
  dismiss = (toast: Toast) =>
    (this.toasts = this.toasts.filter((t) => t !== toast));
  expand = () => (this.isExpanded = true);
  collapse = () => (this.isExpanded = false);

  swiped = (
    toast: Toast,
    _event: PointerEvent,
    info: { offset: { x: number } },
  ) => {
    if (Math.abs(info.offset.x) < 90) return;
    this.swipe = Math.sign(info.offset.x);
    this.dismiss(toast);
  };

  close = (toast: Toast) => {
    this.swipe = 0;
    this.dismiss(toast);
  };

  pose = (index: number) =>
    this.isExpanded
      ? { y: -index * (HEIGHT + GAP), scale: 1, opacity: 1 }
      : { y: -index * 12, scale: 1 - index * 0.06, opacity: index < 3 ? 1 : 0 };

  get hoverArea() {
    return `height: ${this.isExpanded ? this.toasts.length * (HEIGHT + GAP) : HEIGHT + 24}px`;
  }

  exit = (swipe: number) =>
    swipe ? { x: swipe * 320, opacity: 0 } : { scale: 0.8, opacity: 0 };

  <template>
    <div class="ex-toasts">
      <button type="button" class="btn primary" {{on "click" this.add}}>Send a
        notification</button>

      <ol
        class="stack"
        style={{this.hoverArea}}
        {{on "mouseenter" this.expand}}
        {{on "mouseleave" this.collapse}}
      >
        <AnimatePresence @custom={{this.swipe}}>
          {{#each this.toasts key="id" as |toast index|}}
            <motion.li
              class="toast {{toast.tone}}"
              @initial={{hash y=80 scale=0.9 opacity=0}}
              @animate={{this.pose index}}
              @exit={{this.exit}}
              @transition={{hash type="spring" visualDuration=0.4 bounce=0.25}}
              @drag="x"
              @dragConstraints={{hash left=0 right=0}}
              @dragElastic={{0.7}}
              @onDragEnd={{fn this.swiped toast}}
              @style={{hash zIndex=(layer index)}}
            >
              <i class="dot" />
              <div class="copy"><b>{{toast.title}}</b><span
                >{{toast.text}}</span></div>
              <button
                type="button"
                class="close"
                aria-label="Dismiss"
                {{on "click" (fn this.close toast)}}
              >×</button>
            </motion.li>
          {{/each}}
        </AnimatePresence>
      </ol>

      <style>
        .ex-toasts {
          width: min(100%, 340px);
          height: 400px;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: space-between;
        }
        .ex-toasts .stack {
          list-style: none;
          margin: 0;
          padding: 0;
          position: relative;
          width: 100%;
        }
        .ex-toasts .toast {
          box-sizing: border-box;
          position: absolute;
          left: 0;
          right: 0;
          bottom: 0;
          height: 64px;
          margin: 0;
          display: flex;
          align-items: center;
          gap: 12px;
          padding: 0 10px 0 16px;
          border-radius: 16px;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: var(--em-shadow);
          cursor: grab;
          user-select: none;
          touch-action: pan-y;
          transform-origin: 50% 0;
        }
        .ex-toasts .toast:active {
          cursor: grabbing;
        }
        .ex-toasts .dot {
          flex: none;
          width: 10px;
          height: 10px;
          border-radius: 50%;
          background: var(--tone);
          box-shadow: 0 0 0 4px color-mix(in srgb, var(--tone) 22%, transparent);
        }
        .ex-toasts .good {
          --tone: #22c55e;
        }
        .ex-toasts .info {
          --tone: #ffb224;
        }
        .ex-toasts .warn {
          --tone: #ff2e63;
        }
        .ex-toasts .copy {
          flex: 1;
          min-width: 0;
          display: flex;
          flex-direction: column;
          line-height: 1.35;
        }
        .ex-toasts .copy b {
          font-size: 13.5px;
          font-weight: 650;
        }
        .ex-toasts .copy span {
          font-size: 12.5px;
          color: var(--vp-c-text-2);
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .ex-toasts .close {
          width: 28px;
          height: 28px;
          border: 0;
          border-radius: 8px;
          background: none;
          cursor: pointer;
          font-size: 18px;
          line-height: 1;
          color: var(--vp-c-text-3);
        }
        .ex-toasts .close:hover {
          color: var(--vp-c-text-1);
          background: var(--vp-c-default-soft);
        }
      </style>
    </div>
  </template>
}

const layer = (index: number) => 10 - index;

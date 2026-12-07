// Press states with weight. @whileHover and @whileTap give each control its
// feel; the switch knob slides with @layout, the tick draws with pathLength,
// and liking fires a burst of sparks with animate() and stagger().
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, stagger, useAnimate } from 'ember-motion';

const snappy = { type: 'spring', stiffness: 600, damping: 30 } as const;
const sparks = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

export default class MicroInteractions extends Component {
  @tracked isOn = true;
  @tracked isChecked = false;
  @tracked isLiked = false;

  likeScope = useAnimate<HTMLButtonElement>(this);
  like = this.likeScope[0];
  animate = this.likeScope[1];

  get likes() {
    return this.isLiked ? 129 : 128;
  }

  toggle = () => (this.isOn = !this.isOn);
  check = () => (this.isChecked = !this.isChecked);

  toggleLike = () => {
    this.isLiked = !this.isLiked;
    if (!this.isLiked) return;
    this.animate(
      '.heart',
      { scale: [0.3, 1.3, 1] },
      { duration: 0.45, ease: 'easeOut' },
    );
    // Each spark sits in a rotated wrapper, so "up" is a different way for each.
    this.animate(
      '.spark i',
      { y: [0, -42], scale: [0, 1, 0], opacity: [1, 1, 0] },
      { duration: 0.55, ease: 'easeOut', delay: stagger(0.015) },
    );
  };

  <template>
    <div class="ex-micro">
      <div class="control">
        <motion.button
          type="button"
          class="switch {{if this.isOn 'on'}}"
          role="switch"
          aria-checked={{if this.isOn "true" "false"}}
          aria-label="Notifications"
          @whileTap={{hash scale=0.94}}
          {{on "click" this.toggle}}
        >
          <motion.span class="knob" @layout={{true}} @transition={{snappy}} />
        </motion.button>
        <span>Switch</span>
      </div>

      <div class="control">
        <motion.button
          type="button"
          class="check {{if this.isChecked 'on'}}"
          role="checkbox"
          aria-checked={{if this.isChecked "true" "false"}}
          aria-label="Remember me"
          @whileHover={{hash scale=1.08}}
          @whileTap={{hash scale=0.85}}
          @transition={{snappy}}
          {{on "click" this.check}}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true">
            <motion.path
              d="M5 12.5l4.5 4.5L19 7"
              @initial={{false}}
              @animate={{hash
                pathLength=(if this.isChecked 1 0)
                opacity=(if this.isChecked 1 0)
              }}
              @transition={{hash duration=0.25 ease="easeOut"}}
            />
          </svg>
        </motion.button>
        <span>Checkbox</span>
      </div>

      <div class="control">
        <motion.button
          type="button"
          class="like {{if this.isLiked 'on'}}"
          aria-pressed={{if this.isLiked "true" "false"}}
          aria-label="Like"
          @whileHover={{hash y=-2}}
          @whileTap={{hash scale=0.9}}
          @transition={{snappy}}
          {{this.like}}
          {{on "click" this.toggleLike}}
        >
          <span class="burst" aria-hidden="true">
            {{#each sparks as |n|}}
              <span class="spark" style="--n: {{n}}"><i></i></span>
            {{/each}}
            <svg class="heart" viewBox="0 0 24 24">
              <path
                d="M12 20s-7-4.4-7-9.8A4.2 4.2 0 0 1 12 7.6a4.2 4.2 0 0 1 7 2.6C19 15.6 12 20 12 20z"
              />
            </svg>
          </span>
          <span class="likes">{{this.likes}}</span>
        </motion.button>
        <span>Like</span>
      </div>
    </div>

    <style>
      .ex-micro {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        justify-content: center;
        gap: 56px;
      }
      .ex-micro .control {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 18px;
        font-size: 12.5px;
        font-weight: 550;
        color: var(--vp-c-text-3);
      }
      .ex-micro button {
        padding: 0;
        border: 0;
        cursor: pointer;
        font: inherit;
      }
      .ex-micro button:focus-visible {
        outline: 2px solid var(--vp-c-brand-1);
        outline-offset: 3px;
      }

      .ex-micro .switch {
        display: flex;
        width: 84px;
        height: 48px;
        padding: 5px;
        border-radius: 99px;
        background: var(--vp-c-default-1);
        transition: background-color 0.25s;
      }
      .ex-micro .switch.on {
        justify-content: flex-end;
        background: var(--em-ember);
      }
      .ex-micro .knob {
        width: 38px;
        height: 38px;
        border-radius: 50%;
        background: #fff;
        box-shadow: 0 3px 8px rgba(60, 20, 0, 0.3);
      }

      .ex-micro .check {
        display: grid;
        place-items: center;
        width: 48px;
        height: 48px;
        border-radius: 15px;
        background: var(--demo-surface, #fff);
        box-shadow: 0 0 0 2px var(--vp-c-border) inset;
        transition:
          background-color 0.2s,
          box-shadow 0.2s;
      }
      :root.dark .ex-micro .check {
        background: #241f1c;
      }
      .ex-micro .check.on,
      :root.dark .ex-micro .check.on {
        background: var(--em-ember);
        box-shadow: 0 10px 20px -10px rgba(var(--em-glow), 0.9);
      }
      .ex-micro .check svg {
        width: 28px;
        height: 28px;
        fill: none;
        stroke: #fff;
        stroke-width: 3;
        stroke-linecap: round;
        stroke-linejoin: round;
      }

      .ex-micro .like {
        display: flex;
        align-items: center;
        gap: 8px;
        height: 48px;
        padding: 0 20px 0 16px;
        border-radius: 99px;
        font-size: 15px;
        font-weight: 650;
        color: var(--vp-c-text-1);
        background: var(--demo-surface, #fff);
        box-shadow: 0 0 0 1.5px var(--vp-c-border) inset;
        transition:
          color 0.2s,
          box-shadow 0.2s;
      }
      :root.dark .ex-micro .like {
        background: #241f1c;
      }
      .ex-micro .like.on {
        color: var(--em-flame);
        box-shadow: 0 0 0 1.5px var(--em-flame) inset;
      }
      .ex-micro .burst {
        position: relative;
        display: grid;
        place-items: center;
        width: 24px;
        height: 24px;
      }
      .ex-micro .heart {
        width: 24px;
        height: 24px;
        fill: none;
        stroke: currentColor;
        stroke-width: 2;
        stroke-linejoin: round;
      }
      .ex-micro .like.on .heart {
        fill: currentColor;
      }
      .ex-micro .spark {
        position: absolute;
        inset: 0;
        display: grid;
        place-items: center;
        rotate: calc(var(--n) * 36deg);
        pointer-events: none;
      }
      .ex-micro .spark i {
        width: 8px;
        height: 8px;
        border-radius: 50%;
        background: var(--em-amber);
        opacity: 0;
      }
      .ex-micro .spark:nth-child(odd) i {
        background: var(--em-flame);
      }
      .ex-micro .likes {
        font-variant-numeric: tabular-nums;
      }
    </style>
  </template>
}

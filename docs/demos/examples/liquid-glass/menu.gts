// Morphing glass menu. The round button and the panel share a `@layoutId`,
// so one morphs into the other. While it grows, a motion value deepens the
// backdrop blur from clear glass to frosted, and the items stagger in.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  AnimatePresence,
  MotionConfig,
  useMotionTemplate,
  useMotionValue,
} from 'ember-motion';

const items = [
  {
    id: 'share',
    label: 'Share',
    icon: 'M12 15V4m0 0L8 8m4-4 4 4M5 13v5a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-5',
  },
  { id: 'copy', label: 'Duplicate', icon: 'M9 9h10v10H9zM5 15V5h10' },
  {
    id: 'love',
    label: 'Favourite',
    icon: 'M12 19s-7-4.500-7-9.500A4 4 0 0 1 12 7a4 4 0 0 1 7 2.500c0 5-7 9.500-7 9.500z',
  },
  { id: 'edit', label: 'Rename', icon: 'M5 19l1-4L16 5l3 3L9 18zM14 7l3 3' },
  {
    id: 'bin',
    label: 'Delete',
    icon: 'M5 7h14M10 7V5h4v2M7 7l1 12h8l1-12',
    danger: true,
  },
];

const morph = { type: 'spring', stiffness: 280, damping: 24 };
const item = {
  hidden: { opacity: 0, y: -10, scale: 0.92, filter: 'blur(6px)' },
  shown: (index: number) => ({
    opacity: 1,
    y: 0,
    scale: 1,
    filter: 'blur(0px)',
    transition: {
      type: 'spring',
      stiffness: 420,
      damping: 22,
      delay: 0.08 + index * 0.045,
    },
  }),
};

export default class GlassMenu extends Component {
  @tracked isOpen = false;
  @tracked picked = 'Nothing picked yet';

  // Clear glass at rest, frosted when open, so the labels stay readable.
  blur = useMotionValue(2);
  frost = useMotionTemplate`blur(${this.blur}px) saturate(1.8) brightness(1.05)`;

  setOpen = (isOpen: boolean) => {
    this.isOpen = isOpen;
    animate(this.blur, isOpen ? 20 : 2, { duration: 0.4 });
  };
  open = () => this.setOpen(true);
  close = () => this.setOpen(false);
  pick = (event: Event) => {
    this.picked = (event.currentTarget as HTMLElement).innerText.trim();
    this.close();
  };
  escape = (event: KeyboardEvent) => event.key === 'Escape' && this.close();

  <template>
    <MotionConfig @reducedMotion="user">
      {{! eslint-disable-next-line ember/template-no-invalid-interactive -- Escape pressed on any button inside closes the menu }}
      <div class="ex-glass-menu" {{on "keydown" this.escape}}>
        <div class="art" aria-hidden="true">
          <i class="sun" /><i class="hill one" /><i class="hill two" /><i
            class="hill three"
          />
        </div>
        <p class="caption"><b>Dune no. 7</b><span
            role="status"
          >{{this.picked}}</span></p>

        <motion.button
          type="button"
          class="glass trigger"
          aria-label="More actions"
          aria-expanded={{if this.isOpen "true" "false"}}
          @layoutId="ex-glass-menu"
          @style={{hash borderRadius=24 backdropFilter=this.frost}}
          @transition={{morph}}
          @whileHover={{hash scale=1.08}}
          @whileTap={{hash scale=1.2}}
          {{on "click" this.open}}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true"><path
              d="M6 12h.01M12 12h.01M18 12h.01"
            /></svg>
        </motion.button>

        <AnimatePresence>
          {{#if this.isOpen}}
            <button
              type="button"
              class="scrim"
              aria-label="Close menu"
              {{on "click" this.close}}
            ></button>
          {{/if}}
          {{#if this.isOpen}}
            <div class="anchor">
              <motion.div
                class="glass panel"
                role="menu"
                @layoutId="ex-glass-menu"
                @style={{hash borderRadius=28 backdropFilter=this.frost}}
                @transition={{morph}}
              >
                {{#each items key="id" as |entry index|}}
                  <motion.button
                    type="button"
                    role="menuitem"
                    class={{if entry.danger "danger"}}
                    @custom={{index}}
                    @variants={{item}}
                    @initial="hidden"
                    @animate="shown"
                    @exit={{hash opacity=0 transition=(hash duration=0.08)}}
                    @whileHover={{hash x=4}}
                    @whileTap={{hash scale=0.96}}
                    {{on "click" this.pick}}
                  >
                    <svg viewBox="0 0 24 24" aria-hidden="true"><path
                        d={{entry.icon}}
                      /></svg>
                    {{entry.label}}
                  </motion.button>
                {{/each}}
              </motion.div>
            </div>
          {{/if}}
        </AnimatePresence>
      </div>
    </MotionConfig>

    <style>
      .ex-glass-menu {
        position: relative;
        width: 100%;
        height: 360px;
        border-radius: 22px;
        overflow: hidden;
      }
      .ex-glass-menu .art {
        position: absolute;
        inset: 0;
        overflow: hidden;
        background: linear-gradient(
          180deg,
          #2b1055 0%,
          #c2255c 45%,
          #ff8a3d 78%,
          #ffd166 100%
        );
      }
      .ex-glass-menu .art i {
        position: absolute;
        border-radius: 50%;
      }
      .ex-glass-menu .sun {
        width: 150px;
        height: 150px;
        right: 22%;
        top: 30%;
        background: radial-gradient(
          circle at 40% 35%,
          #fff6c9,
          #ffd166 55%,
          #ff8a3d
        );
        box-shadow: 0 0 80px 30px rgba(255, 209, 102, 0.45);
      }
      .ex-glass-menu .hill {
        width: 130%;
        height: 320px;
      }
      .ex-glass-menu .one {
        left: -50%;
        bottom: -210px;
        background: linear-gradient(170deg, #ff5a1f, #8f1d5a 60%);
      }
      .ex-glass-menu .two {
        right: -60%;
        bottom: -240px;
        background: linear-gradient(190deg, #ff2e63, #5b1a6e 60%);
      }
      .ex-glass-menu .three {
        left: -10%;
        bottom: -285px;
        background: linear-gradient(180deg, #7a2cff, #24104a 70%);
      }
      .ex-glass-menu .caption {
        position: absolute;
        left: 24px;
        bottom: 20px;
        margin: 0;
        color: #fff;
        display: grid;
        gap: 4px;
        line-height: 1.1;
      }
      .ex-glass-menu .caption b {
        font-size: 26px;
        font-weight: 800;
        letter-spacing: -0.03em;
      }
      .ex-glass-menu .caption span {
        font-size: 13px;
        opacity: 0.8;
      }

      .ex-glass-menu .glass {
        color: #fff;
        background: rgba(255, 255, 255, 0.14);
        box-shadow:
          inset 0 0 0 1px rgba(255, 255, 255, 0.28),
          inset 0 1.5px 1px rgba(255, 255, 255, 0.7),
          inset 0 -8px 14px -8px rgba(255, 255, 255, 0.35),
          0 18px 40px -14px rgba(20, 0, 40, 0.6);
      }
      .ex-glass-menu .trigger {
        position: absolute;
        right: 18px;
        top: 18px;
        width: 48px;
        height: 48px;
        padding: 0;
        border: 0;
        cursor: pointer;
        display: grid;
        place-items: center;
      }
      .ex-glass-menu svg {
        width: 22px;
        height: 22px;
        fill: none;
        stroke: currentColor;
        stroke-width: 1.9;
        stroke-linecap: round;
        stroke-linejoin: round;
      }
      .ex-glass-menu .trigger svg {
        stroke-width: 3;
      }
      .ex-glass-menu .scrim {
        position: absolute;
        inset: 0;
        border: 0;
        background: none;
        cursor: default;
      }
      .ex-glass-menu .anchor {
        position: absolute;
        right: 18px;
        top: 18px;
      }
      .ex-glass-menu .panel {
        width: 216px;
        padding: 8px;
        display: grid;
        gap: 2px;
      }
      .ex-glass-menu .panel button {
        display: flex;
        align-items: center;
        gap: 12px;
        height: 42px;
        padding: 0 12px;
        border: 0;
        border-radius: 20px;
        background: none;
        color: inherit;
        font: 600 14.5px/1 var(--vp-font-family-base);
        cursor: pointer;
        text-align: left;
        text-shadow: 0 1px 2px rgba(40, 0, 40, 0.35);
        transition: background-color 0.2s;
      }
      .ex-glass-menu .panel button:hover,
      .ex-glass-menu .panel button:focus-visible {
        background: rgba(255, 255, 255, 0.18);
        outline: none;
      }
      .ex-glass-menu .panel .danger {
        color: #ffd0d8;
      }
      .ex-glass-menu button:focus-visible {
        outline: 2px solid #fff;
        outline-offset: 2px;
      }
    </style>
  </template>
}

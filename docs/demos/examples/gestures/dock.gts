// Magnifying dock. The pointer's x goes into one motion value; every icon
// maps its own distance from it to a size with useTransform, and useSpring
// smooths the result. No re-renders happen while the pointer moves.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  createRef,
  useMotionValue,
  useSpring,
  useTransform,
} from 'ember-motion';
import type { MotionValue } from 'ember-motion';

interface App {
  name: string;
  tint: string;
  glyph: string;
}

const apps: App[] = [
  {
    name: 'Campfire',
    tint: '#ffb224, #ff5a1f',
    glyph:
      'M12 3c1 3 4.5 5 4.5 9a4.5 4.5 0 0 1-9 0c0-1.6.6-2.8 1.5-3.7.4 1.2 1 1.9 1.7 2.2C10.5 8.5 11.4 6 12 3z',
  },
  {
    name: 'Compass',
    tint: '#ff8a1f, #ff2e63',
    glyph: 'M4 12a8 8 0 1 0 16 0a8 8 0 1 0-16 0M15 9l-1.8 4.2L9 15l1.8-4.2z',
  },
  {
    name: 'Letters',
    tint: '#ff5a1f, #d81b72',
    glyph: 'M4 7h16v11H4zM4 8l8 5.5L20 8',
  },
  {
    name: 'Tunes',
    tint: '#ffd66b, #ff8a1f',
    glyph:
      'M9 17V6l9-2v11M5 17a2 2 0 1 0 4 0a2 2 0 1 0-4 0M14 15a2 2 0 1 0 4 0a2 2 0 1 0-4 0',
  },
  {
    name: 'Lens',
    tint: '#ff7a59, #ff2e63',
    glyph: 'M4 8h3.5L9 6h6l1.5 2H20v10H4zM9 13a3 3 0 1 0 6 0a3 3 0 1 0-6 0',
  },
  {
    name: 'Charts',
    tint: '#ffb224, #ff3d4f',
    glyph: 'M5 19v-7M12 19V5M19 19v-10',
  },
  {
    name: 'Mixer',
    tint: '#8a7468, #3d302a',
    glyph:
      'M5 8h7M16 8h3M5 16h3M12 16h7M12 8a2 2 0 1 0 4 0a2 2 0 1 0-4 0M8 16a2 2 0 1 0 4 0a2 2 0 1 0-4 0',
  },
];

interface DockIconSignature {
  Args: {
    app: App;
    pointerX: MotionValue<number>;
    isOpen: boolean;
    onOpen: (app: App) => void;
  };
}

class DockIcon extends Component<DockIconSignature> {
  ref = createRef<HTMLButtonElement>();

  // How far the pointer is from this icon's center.
  distance = useTransform(this.args.pointerX, (x: number) => {
    const box = this.ref.current?.getBoundingClientRect();
    return box ? x - (box.left + box.width / 2) : Infinity;
  });
  size = useSpring(useTransform(this.distance, [-130, 0, 130], [46, 86, 46]), {
    mass: 0.1,
    stiffness: 170,
    damping: 12,
  });
  hop = useMotionValue(0);

  open = () => {
    animate(this.hop, [0, -26, 0, -9, 0], { duration: 0.7, ease: 'easeOut' });
    this.args.onOpen(this.args.app);
  };

  <template>
    <motion.button
      type="button"
      class="icon {{if @isOpen 'open'}}"
      aria-label={{@app.name}}
      aria-pressed={{if @isOpen "true" "false"}}
      style="background-image: linear-gradient(145deg, {{@app.tint}})"
      @style={{hash width=this.size height=this.size y=this.hop}}
      {{this.ref}}
      {{on "click" this.open}}
    >
      <span class="label">{{@app.name}}</span>
      <svg viewBox="0 0 24 24" aria-hidden="true"><path
          d={{@app.glyph}}
        /></svg>
    </motion.button>
  </template>
}

export default class Dock extends Component {
  pointerX = useMotionValue(Infinity);
  @tracked open: string[] = ['Campfire'];

  track = (event: PointerEvent) => this.pointerX.set(event.clientX);
  leave = () => this.pointerX.set(Infinity);

  isOpen = (app: App) => this.open.includes(app.name);
  toggle = (app: App) => {
    this.open = this.isOpen(app)
      ? this.open.filter((name) => name !== app.name)
      : [...this.open, app.name];
  };

  <template>
    <div class="ex-dock">
      <p class="hint">Sweep the pointer across the dock</p>
      <div
        class="shelf"
        {{on "pointermove" this.track}}
        {{on "pointerleave" this.leave}}
      >
        {{#each apps key="name" as |app|}}
          <DockIcon
            @app={{app}}
            @pointerX={{this.pointerX}}
            @isOpen={{this.isOpen app}}
            @onOpen={{fn this.toggle app}}
          />
        {{/each}}
      </div>
    </div>

    <style>
      .ex-dock {
        display: flex;
        flex-direction: column;
        align-items: center;
        justify-content: flex-end;
        gap: 84px;
        height: 250px;
      }
      .ex-dock .hint {
        margin: 0;
        font-size: 13px;
        color: var(--vp-c-text-3);
      }
      .ex-dock .shelf {
        display: flex;
        align-items: flex-end;
        gap: 10px;
        height: 66px;
        padding: 0 12px 10px;
        border-radius: 22px;
        border: 1px solid rgba(120, 90, 70, 0.16);
        background: rgba(255, 255, 255, 0.7);
        box-shadow:
          0 1px 0 rgba(255, 255, 255, 0.8) inset,
          0 18px 40px -18px rgba(60, 30, 10, 0.35);
        backdrop-filter: blur(12px);
      }
      :root.dark .ex-dock .shelf {
        background: rgba(48, 40, 36, 0.7);
        border-color: rgba(255, 220, 200, 0.12);
        box-shadow:
          0 1px 0 rgba(255, 255, 255, 0.06) inset,
          0 18px 40px -18px #000;
      }
      .ex-dock .icon {
        position: relative;
        flex: none;
        display: grid;
        place-items: center;
        width: 46px;
        height: 46px;
        padding: 0;
        border: 0;
        border-radius: 26%;
        cursor: pointer;
        box-shadow:
          0 1px 0 rgba(255, 255, 255, 0.45) inset,
          0 8px 16px -8px rgba(120, 30, 0, 0.6);
      }
      .ex-dock .icon:focus-visible {
        outline: 2px solid var(--vp-c-brand-1);
        outline-offset: 3px;
      }
      .ex-dock .icon svg {
        width: 54%;
        height: 54%;
        fill: none;
        stroke: #fff;
        stroke-width: 1.7;
        stroke-linecap: round;
        stroke-linejoin: round;
      }
      .ex-dock .icon::after {
        content: "";
        position: absolute;
        bottom: -7px;
        left: 50%;
        width: 4px;
        height: 4px;
        margin-left: -2px;
        border-radius: 50%;
        background: var(--vp-c-text-2);
        opacity: 0;
        transition: opacity 0.2s;
      }
      .ex-dock .icon.open::after {
        opacity: 1;
      }
      .ex-dock .label {
        position: absolute;
        bottom: calc(100% + 10px);
        left: 50%;
        translate: -50% 4px;
        padding: 3px 9px;
        border-radius: 7px;
        white-space: nowrap;
        pointer-events: none;
        font: 600 12px/1.5 var(--vp-font-family-base);
        color: #fff;
        background: rgba(33, 26, 22, 0.9);
        opacity: 0;
        transition:
          opacity 0.15s,
          translate 0.15s;
      }
      .ex-dock .icon:hover .label {
        opacity: 1;
        translate: -50% 0;
      }
    </style>
  </template>
}

// Vertical scrolling moves a strip of cards sideways. The strip is pinned with
// position: sticky while a tall track scrolls behind it; its x is the scroll
// progress times the distance the strip overflows. Scroll velocity adds a lean.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import {
  motion,
  MotionText,
  createRef,
  useScroll,
  useSpring,
  useTransform,
  useVelocity,
} from 'ember-motion';

const cards = [
  { title: 'Kindling', note: 'Dry twigs catch first', hue: 42 },
  { title: 'Spark', note: 'One strike of flint', hue: 30 },
  { title: 'Flame', note: 'Feed it slowly', hue: 16 },
  { title: 'Blaze', note: 'Stand well back', hue: 2 },
  { title: 'Embers', note: 'Glowing, patient heat', hue: 344 },
  { title: 'Ash', note: 'Warm until morning', hue: 322 },
].map((card, i) => ({ ...card, number: `0${i + 1}` }));

export default class HorizontalGallery extends Component {
  panel = createRef();
  strip = createRef();
  scroll = useScroll(this, { container: this.panel });
  progress = useSpring(this.scroll.scrollYProgress, {
    stiffness: 180,
    damping: 28,
  });

  x = useTransform(this.progress, (p: number) => {
    const strip = this.strip.current;
    return strip
      ? -p * (strip.scrollWidth - strip.parentElement!.clientWidth)
      : 0;
  });
  // Cards lean back in proportion to how fast you scroll.
  skewX = useSpring(
    useTransform(
      useVelocity(this.scroll.scrollY, this),
      [-1800, 0, 1800],
      [12, 0, -12],
    ),
    { stiffness: 300, damping: 30 },
  );
  current = useTransform(this.progress, (p: number) =>
    String(Math.round(p * (cards.length - 1)) + 1).padStart(2, '0'),
  );

  <template>
    <div class="ex-gallery">
      <div
        class="panel"
        tabindex="0"
        aria-label="Scrollable gallery"
        {{this.panel}}
      >
        <div class="track">
          <div class="pinned">
            <header>
              <strong>How to build a fire</strong>
              <span><MotionText @value={{this.current}} />
                / 06 · scroll ↓</span>
            </header>
            <motion.ul class="strip" {{this.strip}} @style={{hash x=this.x}}>
              {{#each cards as |card|}}
                <motion.li
                  style="--hue: {{card.hue}}"
                  @style={{hash skewX=this.skewX}}
                  @whileHover={{hash y=-8 scale=1.03}}
                >
                  <b>{{card.number}}</b>
                  <h4>{{card.title}}</h4>
                  <p>{{card.note}}</p>
                </motion.li>
              {{/each}}
            </motion.ul>
            <div class="rail"><motion.i
                @style={{hash scaleX=this.progress}}
              /></div>
          </div>
        </div>
      </div>
    </div>
    <style>
      .ex-gallery {
        width: min(100%, 560px);
      }
      .ex-gallery .panel {
        height: 320px;
        overflow-y: auto;
        scrollbar-width: none;
        border-radius: 20px;
        background: var(--demo-surface, #fff);
        border: 1px solid var(--vp-c-divider);
      }
      .ex-gallery .track {
        height: 1400px;
      }
      .ex-gallery .pinned {
        position: sticky;
        top: 0;
        height: 318px;
        overflow: hidden;
        display: flex;
        flex-direction: column;
        justify-content: space-between;
        padding: 18px 0;
      }
      .ex-gallery header {
        display: flex;
        justify-content: space-between;
        padding: 0 22px;
        font-size: 13px;
        color: var(--vp-c-text-2);
        font-variant-numeric: tabular-nums;
      }
      .ex-gallery header strong {
        color: var(--vp-c-text-1);
      }
      .ex-gallery .strip {
        display: flex;
        gap: 16px;
        width: max-content;
        margin: 0;
        padding: 0 22px;
        list-style: none;
      }
      .ex-gallery li {
        position: relative;
        width: 170px;
        height: 200px;
        margin: 0;
        padding: 16px;
        border-radius: 18px;
        color: #fff;
        overflow: hidden;
        display: flex;
        flex-direction: column;
        justify-content: flex-end;
        background:
          radial-gradient(
            120% 80% at 80% 0%,
            hsl(calc(var(--hue) + 18) 100% 68%),
            transparent 60%
          ),
          linear-gradient(
            160deg,
            hsl(var(--hue) 100% 56%),
            hsl(calc(var(--hue) - 26) 88% 44%)
          );
        box-shadow: 0 18px 30px -18px hsl(var(--hue) 90% 40% / 0.9);
      }
      .ex-gallery li b {
        position: absolute;
        top: 4px;
        right: 12px;
        font-size: 64px;
        line-height: 1;
        letter-spacing: -0.05em;
        opacity: 0.22;
      }
      .ex-gallery li h4 {
        margin: 0;
        font-size: 20px;
        font-weight: 800;
        letter-spacing: -0.02em;
      }
      .ex-gallery li p {
        margin: 2px 0 0;
        font-size: 12.5px;
        line-height: 1.4;
        opacity: 0.9;
      }
      .ex-gallery .rail {
        height: 4px;
        margin: 0 22px;
        border-radius: 2px;
        overflow: hidden;
        background: var(--vp-c-default-soft, rgba(120, 96, 78, 0.12));
      }
      .ex-gallery .rail i {
        display: block;
        height: 100%;
        transform-origin: 0 50%;
        background: var(--em-gradient);
      }
    </style>
  </template>
}

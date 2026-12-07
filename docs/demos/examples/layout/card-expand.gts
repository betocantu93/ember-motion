// Each card and the detail panel share a `@layoutId`, and so do their artwork
// and title. Opening a card mounts the panel, and Motion morphs one into the
// other. AnimatePresence keeps the panel around long enough to morph back.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { concat, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

interface Cabin {
  id: string;
  name: string;
  place: string;
  art: string;
  blurb: string;
}

const cabins: Cabin[] = [
  {
    id: 'ridge',
    name: 'Ember Ridge',
    place: 'High desert · 2 guests',
    art: 'linear-gradient(160deg, #ffb224, #ff5a1f 60%, #b3261e)',
    blurb:
      'A copper-roofed hideout above the canyon. Sunsets last an hour here, and the stove is already lit.',
  },
  {
    id: 'dunes',
    name: 'Amber Dunes',
    place: 'Coastal sands · 4 guests',
    art: 'linear-gradient(160deg, #ffe08a, #ffb224 55%, #f0791a)',
    blurb:
      'Wake up to wind-combed sand and a horizon with nothing on it. Bring a kite and a long book.',
  },
  {
    id: 'coast',
    name: 'Flame Coast',
    place: 'Sea cliffs · 3 guests',
    art: 'linear-gradient(160deg, #ff8a5c, #ff2e63 60%, #8f1d5a)',
    blurb:
      'Perched over a pink-rock cove. The tide pools glow at dusk and the outdoor tub faces due west.',
  },
  {
    id: 'lake',
    name: 'Cinder Lake',
    place: 'Pine forest · 6 guests',
    art: 'linear-gradient(160deg, #a78bfa, #7c3aed 55%, #3b1d8f)',
    blurb:
      'A black-timber lodge on still water. Canoes on the dock, and more stars than you can count.',
  },
  {
    id: 'mesa',
    name: 'Saffron Mesa',
    place: 'Red rock · 2 guests',
    art: 'linear-gradient(160deg, #fcd34d, #fb7185 60%, #be185d)',
    blurb:
      'A glass cube on a tabletop mountain. The silence is the amenity. So is the telescope.',
  },
  {
    id: 'fjord',
    name: 'Slate Fjord',
    place: 'Northern water · 5 guests',
    art: 'linear-gradient(160deg, #5eead4, #0ea5a4 55%, #0f4c5c)',
    blurb:
      'A boathouse at the end of the road. Sauna, cold plunge, and a rowing boat named Gloria.',
  },
];

const morph = { type: 'spring', visualDuration: 0.45, bounce: 0.18 };

export default class CardExpand extends Component {
  @tracked selected: Cabin | null = null;

  open = (cabin: Cabin) => (this.selected = cabin);
  close = () => (this.selected = null);

  <template>
    <div class="ex-card-expand">
      <ul class="cabins">
        {{#each cabins key="id" as |cabin|}}
          <li>
            <motion.button
              type="button"
              class="cabin"
              aria-label="Open {{cabin.name}}"
              @layoutId={{concat "cabin-" cabin.id}}
              @style={{hash borderRadius=18}}
              @transition={{morph}}
              @whileHover={{hash y=-4}}
              @whileTap={{hash scale=0.97}}
              {{on "click" (fn this.open cabin)}}
            >
              <motion.div
                class="art"
                @layoutId={{concat "art-" cabin.id}}
                @style={{hash background=cabin.art borderRadius=12}}
                @transition={{morph}}
              />
              <motion.span
                class="name"
                @layoutId={{concat "name-" cabin.id}}
                @transition={{morph}}
              >
                {{cabin.name}}
              </motion.span>
            </motion.button>
          </li>
        {{/each}}
      </ul>

      <AnimatePresence>
        {{#if this.selected}}
          <motion.button
            type="button"
            class="backdrop"
            aria-label="Close"
            @initial={{hash opacity=0}}
            @animate={{hash opacity=1}}
            @exit={{hash opacity=0}}
            {{on "click" this.close}}
          />
        {{/if}}
        {{#if this.selected}}
          <div class="overlay">
            <motion.article
              class="detail"
              @layoutId={{concat "cabin-" this.selected.id}}
              @style={{hash borderRadius=24}}
              @transition={{morph}}
            >
              <motion.div
                class="art"
                @layoutId={{concat "art-" this.selected.id}}
                @style={{hash background=this.selected.art borderRadius=16}}
                @transition={{morph}}
              />
              <motion.span
                class="name"
                @layoutId={{concat "name-" this.selected.id}}
                @transition={{morph}}
              >
                {{this.selected.name}}
              </motion.span>
              <motion.div
                class="body"
                @initial={{hash opacity=0 y=12}}
                @animate={{hash opacity=1 y=0 transition=(hash delay=0.15)}}
                @exit={{hash opacity=0 transition=(hash duration=0.1)}}
              >
                <small>{{this.selected.place}}</small>
                <p>{{this.selected.blurb}}</p>
                <button
                  type="button"
                  class="btn primary"
                  {{on "click" this.close}}
                >Done</button>
              </motion.div>
            </motion.article>
          </div>
        {{/if}}
      </AnimatePresence>

      <style>
        .ex-card-expand {
          position: relative;
          width: 100%;
          max-width: 600px;
          height: 400px;
        }
        .ex-card-expand .cabins {
          list-style: none;
          margin: 0;
          padding: 0;
          height: 100%;
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          grid-template-rows: repeat(2, 1fr);
          gap: 14px;
        }
        .ex-card-expand .cabins li {
          margin: 0;
          display: flex;
        }
        .ex-card-expand .cabin,
        .ex-card-expand .detail {
          box-sizing: border-box;
          display: flex;
          flex-direction: column;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: var(--em-shadow);
          color: var(--vp-c-text-1);
          text-align: left;
        }
        .ex-card-expand .cabin {
          flex: 1;
          gap: 10px;
          padding: 8px 8px 12px;
          cursor: pointer;
          font: inherit;
        }
        .ex-card-expand .cabin:focus-visible {
          outline: 2px solid var(--vp-c-brand-1);
          outline-offset: 2px;
        }
        .ex-card-expand .art {
          flex: 1;
          min-height: 0;
          position: relative;
          overflow: hidden;
        }
        .ex-card-expand .art::after {
          content: "";
          position: absolute;
          inset: 0;
          background:
            radial-gradient(
              circle at 72% 30%,
              rgba(255, 255, 255, 0.85) 0 9%,
              transparent 9.5%
            ),
            radial-gradient(
              120% 60% at 20% 110%,
              rgba(0, 0, 0, 0.28) 0 50%,
              transparent 50.5%
            ),
            radial-gradient(
              120% 50% at 90% 115%,
              rgba(0, 0, 0, 0.18) 0 50%,
              transparent 50.5%
            );
        }
        .ex-card-expand .name {
          align-self: flex-start;
          padding: 0 6px;
          font-weight: 650;
          font-size: 14px;
          letter-spacing: -0.01em;
        }
        .ex-card-expand .backdrop {
          position: absolute;
          inset: -40px;
          border: 0;
          padding: 0;
          cursor: zoom-out;
          background: color-mix(in srgb, var(--demo-stage-bg) 70%, transparent);
          backdrop-filter: blur(6px);
        }
        .ex-card-expand .overlay {
          position: absolute;
          inset: 0;
          display: grid;
          place-items: center;
          pointer-events: none;
        }
        .ex-card-expand .detail {
          width: min(360px, 100%);
          height: 380px;
          padding: 10px 10px 18px;
          gap: 14px;
          pointer-events: auto;
        }
        .ex-card-expand .detail .art {
          flex: none;
          height: 180px;
        }
        .ex-card-expand .detail .name {
          padding: 0 10px;
          font-size: 22px;
        }
        .ex-card-expand .body {
          padding: 0 10px;
          display: flex;
          flex-direction: column;
          gap: 8px;
          align-items: flex-start;
        }
        .ex-card-expand .body small {
          color: var(--vp-c-brand-1);
          font-weight: 600;
          font-size: 12px;
        }
        .ex-card-expand .body p {
          margin: 0 0 6px;
          color: var(--vp-c-text-2);
          font-size: 13.5px;
          line-height: 1.55;
        }
      </style>
    </div>
  </template>
}

// Every tile has `@layout`, so whenever the array changes order each tile
// springs to its new cell. `popLayout` lifts removed tiles out of the flow,
// which lets the rest close the gap while they shrink away.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence } from 'ember-motion';

interface Tile {
  id: number;
  hue: 'amber' | 'ember' | 'flame' | 'violet';
}

const hues: Tile['hue'][] = ['amber', 'ember', 'flame', 'violet'];
const allTiles: Tile[] = Array.from({ length: 16 }, (_, i) => ({
  id: i + 1,
  hue: hues[(i * 7 + (i >> 2)) % 4]!,
}));
const filters = ['all', ...hues] as const;
type Filter = (typeof filters)[number];

export default class ShuffleGrid extends Component {
  @tracked order = allTiles;
  @tracked filter: Filter = 'all';

  get tiles() {
    return this.order.filter(
      (tile) => this.filter === 'all' || tile.hue === this.filter,
    );
  }

  isFilter = (filter: Filter) => filter === this.filter;
  setFilter = (filter: Filter) => (this.filter = filter);
  shuffle = () =>
    (this.order = [...this.order].sort(() => Math.random() - 0.5));
  sort = () => (this.order = [...this.order].sort((a, b) => a.id - b.id));
  group = () =>
    (this.order = [...this.order].sort(
      (a, b) => hues.indexOf(a.hue) - hues.indexOf(b.hue) || a.id - b.id,
    ));

  <template>
    <div class="ex-shuffle">
      <div class="toolbar">
        <button
          type="button"
          class="btn primary"
          {{on "click" this.shuffle}}
        >Shuffle</button>
        <button type="button" class="btn" {{on "click" this.sort}}>Sort</button>
        <button
          type="button"
          class="btn"
          {{on "click" this.group}}
        >Group</button>
        <span class="swatches">
          {{#each filters as |filter|}}
            <button
              type="button"
              class="swatch {{filter}}"
              aria-label="Show {{filter}}"
              aria-pressed={{if (this.isFilter filter) "true" "false"}}
              {{on "click" (fn this.setFilter filter)}}
            />
          {{/each}}
        </span>
      </div>

      <ul class="tiles">
        <AnimatePresence @mode="popLayout" @initial={{false}}>
          {{#each this.tiles key="id" as |tile|}}
            <motion.li
              class="tile {{tile.hue}}"
              @layout={{true}}
              @initial={{hash scale=0 opacity=0}}
              @animate={{hash scale=1 opacity=1}}
              @exit={{hash scale=0 opacity=0}}
              @whileHover={{hash scale=1.08 rotate=-3}}
              @transition={{hash type="spring" visualDuration=0.45 bounce=0.25}}
            >
              {{tile.id}}
            </motion.li>
          {{/each}}
        </AnimatePresence>
      </ul>

      <style>
        .ex-shuffle {
          width: min(100%, 420px);
          display: flex;
          flex-direction: column;
          gap: 16px;
        }
        .ex-shuffle .toolbar {
          display: flex;
          align-items: center;
          gap: 8px;
        }
        .ex-shuffle .swatches {
          margin-left: auto;
          display: flex;
          gap: 6px;
        }
        .ex-shuffle .swatch {
          width: 22px;
          height: 22px;
          padding: 0;
          border-radius: 50%;
          border: 2px solid var(--demo-stage-bg);
          cursor: pointer;
          transition:
            box-shadow 0.2s,
            transform 0.3s var(--em-spring);
        }
        .ex-shuffle .swatch:hover {
          transform: scale(1.15);
        }
        .ex-shuffle .swatch[aria-pressed="true"] {
          box-shadow: 0 0 0 2px var(--vp-c-text-1);
        }
        .ex-shuffle .all {
          background: conic-gradient(
            #ffb224,
            #ff5a1f,
            #ff2e63,
            #8b5cf6,
            #ffb224
          );
        }
        .ex-shuffle .amber {
          background: linear-gradient(135deg, #ffd66b, #ffb224 55%, #ff8a1f);
        }
        .ex-shuffle .ember {
          background: linear-gradient(135deg, #ff9a3d, #ff5a1f 60%, #e0390b);
        }
        .ex-shuffle .flame {
          background: linear-gradient(135deg, #ff7a59, #ff2e63 60%, #d81b72);
        }
        .ex-shuffle .violet {
          background: linear-gradient(135deg, #b79bff, #8b5cf6 60%, #5b34d6);
        }
        .ex-shuffle .tiles {
          list-style: none;
          margin: 0;
          padding: 0;
          position: relative;
          height: 388px;
          display: grid;
          grid-template-columns: repeat(4, 1fr);
          grid-auto-rows: 88px;
          gap: 12px;
        }
        .ex-shuffle .tile {
          margin: 0;
          border-radius: 20px;
          display: grid;
          place-items: center;
          color: #fff;
          font-weight: 750;
          font-size: 22px;
          user-select: none;
          box-shadow:
            0 1px 0 rgba(255, 255, 255, 0.4) inset,
            0 12px 24px -12px rgba(60, 20, 0, 0.5);
        }
      </style>
    </div>
  </template>
}

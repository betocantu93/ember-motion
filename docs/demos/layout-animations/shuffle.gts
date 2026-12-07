import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { motion } from 'ember-motion';

const tile = (color: string) =>
  htmlSafe(
    `width: 70px; height: 70px; border-radius: 16px; background: ${color}`,
  );

const colors = [
  '#ffb224',
  '#ff8a1f',
  '#ff5a1f',
  '#ff2e63',
  '#d81b72',
  '#a01860',
];

function shuffle<T>(items: T[]) {
  const copy = [...items];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j]!, copy[i]!];
  }
  return copy;
}

export default class Shuffle extends Component {
  @tracked colors = colors;

  shuffle = () => (this.colors = shuffle(this.colors));

  <template>
    <div class="stage-col">
      <div
        style="display: grid; grid-template-columns: repeat(3, 70px); gap: 12px"
      >
        {{#each this.colors key="@identity" as |color|}}
          <motion.div
            style={{tile color}}
            @layout={{true}}
            @transition={{hash type="spring" visualDuration=0.4 bounce=0.25}}
          />
        {{/each}}
      </div>
      <button
        type="button"
        class="btn primary"
        {{on "click" this.shuffle}}
      >Shuffle</button>
    </div>
  </template>
}

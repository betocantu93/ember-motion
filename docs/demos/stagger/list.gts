import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { animate, stagger } from 'ember-motion';

type Origin = 'first' | 'center' | 'last' | 'edges' | 'random';

const boxes = [1, 2, 3, 4, 5, 6, 7];
const origins: Origin[] = ['first', 'center', 'last', 'edges', 'random'];

export default class StaggerList extends Component {
  @tracked from: Origin = 'first';

  play = (from: Origin, event: MouseEvent) => {
    this.from = from;
    const stage = (event.currentTarget as HTMLElement).closest('.stage-col')!;
    animate(
      stage.querySelectorAll('.box'),
      { y: [0, -40, 0], scale: [1, 1.15, 1] },
      { duration: 0.5, delay: stagger(0.06, { from }) },
    );
  };

  isActive = (from: Origin) => this.from === from;

  <template>
    <div class="stage-col">
      <div
        class="stage-row"
        style="--demo-gap: 10px; height: 100px; align-items: flex-end"
      >
        {{#each boxes as |n|}}
          <div class="box sm">{{n}}</div>
        {{/each}}
      </div>
      <div class="stage-row" style="--demo-gap: 8px">
        {{#each origins as |origin|}}
          <button
            type="button"
            class="btn {{if (this.isActive origin) 'primary'}}"
            {{on "click" (fn this.play origin)}}
          >from: "{{origin}}"</button>
        {{/each}}
      </div>
    </div>
  </template>
}

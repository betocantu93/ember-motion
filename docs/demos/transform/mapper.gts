import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { htmlSafe } from '@ember/template';
import { transform, mix, clamp, wrap } from 'ember-motion';

// Create the mappers once and reuse them on every input.
const toColor = transform([0, 50, 100], ['#7c3aed', '#ff5a1f', '#ffb224']);
const toRadius = transform([0, 100], [50, 8]);
const toRotate = transform([0, 100], [0, 180], { ease: (p: number) => p * p });

export default class Mapper extends Component {
  @tracked input = 30;

  update = (event: Event) =>
    (this.input = Number((event.target as HTMLInputElement).value));

  get style() {
    return htmlSafe(
      `background: ${toColor(this.input)}; border-radius: ${toRadius(this.input)}%; transform: rotate(${toRotate(this.input)}deg)`,
    );
  }

  get readout() {
    const v = this.input;
    return [
      `mix(0, 10, ${v / 100}) = ${mix(0, 10, v / 100).toFixed(1)}`,
      `clamp(20, 80, ${v}) = ${clamp(20, 80, v)}`,
      `wrap(0, 30, ${v}) = ${wrap(0, 30, v)}`,
    ];
  }

  <template>
    <div class="stage-col" style="width: min(100%, 360px)">
      <div class="box" style={{this.style}}></div>
      <input
        type="range"
        min="0"
        max="100"
        value={{this.input}}
        aria-label="Input"
        style="width: 100%; accent-color: var(--em-ember)"
        {{on "input" this.update}}
      />
      <code style="font-size: 12px; text-align: center; line-height: 1.7">
        {{#each this.readout as |line|}}{{line}}<br />{{/each}}
      </code>
    </div>
  </template>
}

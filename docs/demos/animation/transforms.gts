import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

export default class Transforms extends Component {
  @tracked x = 0;
  @tracked rotate = 0;
  @tracked scale = 1;

  update = (key: 'x' | 'rotate' | 'scale', event: Event) => {
    this[key] = Number((event.target as HTMLInputElement).value);
  };

  setX = (e: Event) => this.update('x', e);
  setRotate = (e: Event) => this.update('rotate', e);
  setScale = (e: Event) => this.update('scale', e);

  <template>
    <div class="stage-col" style="gap: 32px">
      <motion.div
        class="box"
        @animate={{hash x=this.x rotate=this.rotate scale=this.scale}}
        @transition={{hash type="spring" bounce=0.2}}
      />
      <div
        style="display: grid; grid-template-columns: auto 200px; gap: 6px 12px; font-size: 13px"
      >
        <label for="t-x">x</label>
        <input
          id="t-x"
          type="range"
          min="-150"
          max="150"
          value={{this.x}}
          {{on "input" this.setX}}
        />
        <label for="t-rotate">rotate</label>
        <input
          id="t-rotate"
          type="range"
          min="-180"
          max="180"
          value={{this.rotate}}
          {{on "input" this.setRotate}}
        />
        <label for="t-scale">scale</label>
        <input
          id="t-scale"
          type="range"
          min="0.5"
          max="1.5"
          step="0.05"
          value={{this.scale}}
          {{on "input" this.setScale}}
        />
      </div>
    </div>
  </template>
}

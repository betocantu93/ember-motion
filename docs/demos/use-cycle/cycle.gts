import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, useCycle } from 'ember-motion';

export default class Cycle extends Component {
  x = useCycle(-120, 0, 120);
  color = useCycle('#ff5a1f', '#ffb224', '#ff2e63', '#7c3aed');

  next = () => {
    this.x.cycle();
    this.color.cycle();
  };

  <template>
    <div class="stage-col">
      <motion.div
        class="box"
        @animate={{hash x=this.x.current backgroundColor=this.color.current}}
        @transition={{hash type="spring" bounce=0.35}}
        style="background-image: none"
        {{on "click" this.next}}
      />
      <div class="stage-row">
        <button
          type="button"
          class="btn primary"
          {{on "click" this.next}}
        >Cycle</button>
        <span class="pill">x: {{this.x.current}}</span>
      </div>
    </div>
  </template>
}

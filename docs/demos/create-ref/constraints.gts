import Component from '@glimmer/component';
import { motion, createRef } from 'ember-motion';

export default class Constraints extends Component {
  // Used as a modifier below; `this.area.current` is the element once rendered.
  area = createRef();

  <template>
    <div class="drag-area" {{this.area}}>
      <motion.div
        class="box sm"
        @drag={{true}}
        @dragConstraints={{this.area}}
        @dragElastic={{0.2}}
      />
    </div>
  </template>
}

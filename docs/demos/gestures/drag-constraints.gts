import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef } from 'ember-motion';

export default class DragConstraints extends Component {
  area = createRef();

  <template>
    <div class="drag-area" {{this.area}}>
      <motion.div
        class="box sm"
        @drag={{true}}
        @dragConstraints={{this.area}}
        @dragElastic={{0.2}}
        @whileDrag={{hash scale=1.2}}
      />
    </div>
  </template>
}

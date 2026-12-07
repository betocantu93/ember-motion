import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, createRef, useDragControls } from 'ember-motion';

export default class Scrubber extends Component {
  track = createRef();
  dragControls = useDragControls();

  // Press anywhere on the track: the thumb jumps under the pointer and follows it.
  startDrag = (event: PointerEvent) =>
    this.dragControls.start(event, { snapToCursor: true });

  <template>
    <div
      style="position: relative; width: min(100%, 360px); height: 44px; border-radius: 22px; background: rgba(255, 90, 31, 0.1); display: flex; align-items: center; padding: 0 6px; touch-action: none"
      {{this.track}}
      {{on "pointerdown" this.startDrag}}
    >
      <motion.div
        class="ball sm"
        @drag="x"
        @dragControls={{this.dragControls}}
        @dragConstraints={{this.track}}
        @dragElastic={{0}}
        @dragMomentum={{false}}
        @whileDrag={{hash scale=1.25}}
      />
    </div>
  </template>
}

import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { motion, useDragControls } from 'ember-motion';

export default class Handle extends Component {
  dragControls = useDragControls();

  startDrag = (event: PointerEvent) => this.dragControls.start(event);

  <template>
    <motion.div
      class="card"
      style="width: 220px; touch-action: none"
      @drag={{true}}
      @dragControls={{this.dragControls}}
      @dragListener={{false}}
      @dragSnapToOrigin={{true}}
    >
      <div
        class="pill active"
        style="cursor: grab; margin-bottom: 10px"
        {{on "pointerdown" this.startDrag}}
      >⠿ Drag me here</div>
      <h4>Draggable by its handle</h4>
      <p>Pressing the card body does nothing: dragging only starts from the
        handle.</p>
    </motion.div>
  </template>
}

import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { motion } from 'ember-motion';

interface PanInfo {
  offset: { x: number; y: number };
  velocity: { x: number; y: number };
}

export default class Pan extends Component {
  @tracked offset = '0, 0';
  @tracked velocity = '0, 0';

  pan = (_event: PointerEvent, info: PanInfo) => {
    this.offset = `${Math.round(info.offset.x)}, ${Math.round(info.offset.y)}`;
    this.velocity = `${Math.round(info.velocity.x)}, ${Math.round(info.velocity.y)}`;
  };

  <template>
    <div class="stage-col">
      <motion.div
        class="drag-area"
        style="touch-action: none; cursor: crosshair"
        @onPan={{this.pan}}
      >
        <span style="color: var(--vp-c-text-2)">Pan anywhere in here</span>
      </motion.div>
      <code>offset: {{this.offset}} · velocity: {{this.velocity}}</code>
    </div>
  </template>
}

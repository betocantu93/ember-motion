import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { Reorder, useDragControls } from 'ember-motion';

// Each row starts its drag from the grip only: `@dragListener={{false}}`
// turns off dragging from anywhere, and the grip starts it with drag controls.
class Row extends Component<{ Args: { value: string } }> {
  controls = useDragControls();

  startDrag = (event: PointerEvent) => this.controls.start(event);

  <template>
    <Reorder.Item
      class="list-item"
      style="display: flex; align-items: center; justify-content: space-between"
      @value={{@value}}
      @dragListener={{false}}
      @dragControls={{this.controls}}
    >
      {{@value}}
      <span
        aria-hidden="true"
        style="cursor: grab; touch-action: none; padding: 4px 8px; opacity: 0.55"
        {{on "pointerdown" this.startDrag}}
      >⠿</span>
    </Reorder.Item>
  </template>
}

export default class ReorderHandle extends Component {
  @tracked steps = [
    'Write the draft',
    'Ask for review',
    'Address feedback',
    'Ship it',
  ];

  setSteps = (steps: string[]) => (this.steps = steps);

  <template>
    <Reorder.Group
      class="list"
      style="width: 280px"
      @values={{this.steps}}
      @onReorder={{this.setSteps}}
    >
      {{#each this.steps key="@identity" as |step|}}
        <Row @value={{step}} />
      {{/each}}
    </Reorder.Group>
  </template>
}

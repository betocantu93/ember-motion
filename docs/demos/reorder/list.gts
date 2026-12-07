import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { Reorder } from 'ember-motion';

export default class ReorderList extends Component {
  @tracked items = [
    '🍊 Clementine',
    '🍋 Lemon',
    '🍓 Strawberry',
    '🫐 Blueberry',
  ];

  setItems = (items: string[]) => (this.items = items);

  <template>
    <Reorder.Group
      class="list"
      style="width: 260px"
      @axis="y"
      @values={{this.items}}
      @onReorder={{this.setItems}}
    >
      {{#each this.items key="@identity" as |item|}}
        <Reorder.Item class="list-item" style="cursor: grab" @value={{item}}>
          {{item}}
        </Reorder.Item>
      {{/each}}
    </Reorder.Group>
  </template>
}

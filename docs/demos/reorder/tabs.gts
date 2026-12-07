import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { Reorder } from 'ember-motion';

// A horizontal group: items lift while dragged with `@whileDrag`.
export default class ReorderTabs extends Component {
  @tracked tabs = ['Inbox', 'Drafts', 'Sent', 'Archive'];

  setTabs = (tabs: string[]) => (this.tabs = tabs);

  <template>
    <Reorder.Group
      @as="div"
      @axis="x"
      @values={{this.tabs}}
      @onReorder={{this.setTabs}}
      style="display: flex; gap: 8px"
    >
      {{#each this.tabs key="@identity" as |tab|}}
        <Reorder.Item
          @as="div"
          @value={{tab}}
          @whileDrag={{hash
            scale=1.08
            boxShadow="0 12px 24px -8px rgba(255, 90, 31, 0.45)"
          }}
          class="pill active"
          style="cursor: grab; user-select: none"
        >
          {{tab}}
        </Reorder.Item>
      {{/each}}
    </Reorder.Group>
  </template>
}

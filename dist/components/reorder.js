import ReorderGroup from './reorder-group.js';
import ReorderItem from './reorder-item.js';

/**
 * `<Reorder.Group>` and `<Reorder.Item>`, as in Motion for React.
 *
 * ```gjs
 * <Reorder.Group @axis="y" @values={{this.items}} @onReorder={{this.setItems}}>
 *   {{#each this.items key="@identity" as |item|}}
 *     <Reorder.Item @value={{item}}>{{item}}</Reorder.Item>
 *   {{/each}}
 * </Reorder.Group>
 * ```
 */
const Reorder = {
  Group: ReorderGroup,
  Item: ReorderItem
};

export { Reorder };
//# sourceMappingURL=reorder.js.map

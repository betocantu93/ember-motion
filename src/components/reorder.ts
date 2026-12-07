import ReorderGroup from './reorder-group.gts';
import ReorderItem from './reorder-item.gts';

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
export const Reorder = {
  Group: ReorderGroup,
  Item: ReorderItem,
};

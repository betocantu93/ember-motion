import ReorderGroup from './reorder-group';
import ReorderItem from './reorder-item';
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
export declare const Reorder: {
    Group: typeof ReorderGroup;
    Item: typeof ReorderItem;
};
//# sourceMappingURL=reorder.d.ts.map
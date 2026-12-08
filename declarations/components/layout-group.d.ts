import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { type NodeGroup } from 'motion-dom';
import { ContextBlock } from '../-private/context.ts';
import type { LayoutGroupValue } from '../-private/layout-group.ts';
export interface LayoutGroupSignature {
    Args: {
        /** Namespaces the `layoutId`s inside, so they don't clash with others. */
        id?: string;
        /**
         * `true` (default) inherits the parent group's id and group, `"id"` only
         * the id, `"group"` only the group, `false` neither.
         */
        inherit?: boolean | 'id' | 'group';
    };
    Blocks: {
        default: [];
    };
}
/**
 * Groups elements with `layout` so they animate together when any of them
 * changes layout, and namespaces `layoutId`.
 */
export default class LayoutGroup extends Component<LayoutGroupSignature> {
    block: ContextBlock<"layoutGroup", LayoutGroupValue>;
    private ownGroup?;
    constructor(owner: Owner, args: LayoutGroupSignature['Args']);
    private get parent();
    private get inherit();
    get id(): string | undefined;
    get group(): NodeGroup;
}
//# sourceMappingURL=layout-group.d.ts.map
import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import { nodeGroup, type NodeGroup } from 'motion-dom';
import { ContextBlock, findBlock } from '../-private/context.ts';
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
  Blocks: { default: [] };
}

/**
 * Groups elements with `layout` so they animate together when any of them
 * changes layout, and namespaces `layoutId`.
 */
export default class LayoutGroup extends Component<LayoutGroupSignature> {
  block = new ContextBlock<'layoutGroup', LayoutGroupValue>('layoutGroup', {});
  private ownGroup?: NodeGroup;

  constructor(owner: Owner, args: LayoutGroupSignature['Args']) {
    super(owner, args);
    // eslint-disable-next-line @typescript-eslint/no-this-alias
    const component = this;
    this.block.value = {
      get id() {
        return component.id;
      },
      get group() {
        return component.group;
      },
    };
  }

  private get parent(): LayoutGroupValue | undefined {
    const start = this.block.start;
    return start
      ? findBlock<LayoutGroupValue>(start, 'layoutGroup')?.value
      : undefined;
  }

  private get inherit() {
    return this.args.inherit ?? true;
  }

  get id(): string | undefined {
    const inheritId = this.inherit === true || this.inherit === 'id';
    const parentId = inheritId ? this.parent?.id : undefined;
    const { id } = this.args;
    return parentId && id ? `${parentId}-${id}` : (id ?? parentId);
  }

  get group(): NodeGroup {
    const inheritGroup = this.inherit === true || this.inherit === 'group';
    const parentGroup = inheritGroup ? this.parent?.group : undefined;
    // eslint-disable-next-line ember/no-side-effects -- creates its own group the first time one is needed
    return parentGroup ?? (this.ownGroup ||= nodeGroup());
  }

  <template>{{this.block.start}}{{yield}}{{this.block.end}}</template>
}

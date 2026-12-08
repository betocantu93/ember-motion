import Component from '@glimmer/component';
import { nodeGroup } from 'motion-dom';
import { ContextBlock, findBlock } from '../-private/context.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * Groups elements with `layout` so they animate together when any of them
 * changes layout, and namespaces `layoutId`.
 */
class LayoutGroup extends Component {
  block = new ContextBlock('layoutGroup', {});
  ownGroup;
  constructor(owner, args) {
    super(owner, args);
    // eslint-disable-next-line @typescript-eslint/no-this-alias
    const component = this;
    this.block.value = {
      get id() {
        return component.id;
      },
      get group() {
        return component.group;
      }
    };
  }
  get parent() {
    const start = this.block.start;
    return start ? findBlock(start, 'layoutGroup')?.value : undefined;
  }
  get inherit() {
    return this.args.inherit ?? true;
  }
  get id() {
    const inheritId = this.inherit === true || this.inherit === 'id';
    const parentId = inheritId ? this.parent?.id : undefined;
    const {
      id
    } = this.args;
    return parentId && id ? `${parentId}-${id}` : id ?? parentId;
  }
  get group() {
    const inheritGroup = this.inherit === true || this.inherit === 'group';
    const parentGroup = inheritGroup ? this.parent?.group : undefined;
    // eslint-disable-next-line ember/no-side-effects -- creates its own group the first time one is needed
    return parentGroup ?? (this.ownGroup ||= nodeGroup());
  }
  static {
    setComponentTemplate(precompileTemplate("{{this.block.start}}{{yield}}{{this.block.end}}", {
      strictMode: true
    }), this);
  }
}

export { LayoutGroup as default };
//# sourceMappingURL=layout-group.js.map

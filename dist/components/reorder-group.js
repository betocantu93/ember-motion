import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { element } from 'ember-element-helper';
import { modifier } from 'ember-modifier';
import { invariant } from 'motion-utils';
import { ContextBlock } from '../-private/context.js';
import { motionModifier } from '../-private/motion-modifier.js';
import { ReorderGroupContext } from '../-private/reorder/group.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * A list whose `<Reorder.Item>`s can be reordered by dragging them or with
 * the keyboard.
 *
 * ```gjs
 * <Reorder.Group @axis="y" @values={{this.items}} @onReorder={{this.setItems}}>
 *   {{#each this.items key="@identity" as |item|}}
 *     <Reorder.Item @value={{item}}>{{item}}</Reorder.Item>
 *   {{/each}}
 * </Reorder.Group>
 * ```
 */
class ReorderGroup extends Component {
  context = new ReorderGroupContext(() => this.args);
  block = new ContextBlock('reorder', this.context);
  get tag() {
    return this.args.as ?? 'ul';
  }
  /**
  * Everything else is passed to the group's own motion element. Browser
  * scroll anchoring is disabled on it: when items reorder, it can adjust
  * the scroll position, which interferes with drag position calculations.
  */
  get motionProps() {
    const {
      as: _as,
      axis: _axis,
      values: _values,
      onReorder: _onReorder,
      style,
      ...props
    } = this.args;
    return {
      ...props,
      style: {
        overflowAnchor: 'none',
        ...style
      }
    };
  }
  /**
  * Keeps the group's element, and runs after each render with new
  * `values`, as React's effects do.
  */
  didRender = modifier((element, [_values]) => {
    invariant(Boolean(this.args.values), 'Reorder.Group must be provided a values prop');
    this.context.groupRef.current = element;
    this.context.didRenderValues();
  });
  /**
  * A release that ends a reordering drag isn't a click. Browsers only
  * click an element holding both the press and release targets, so
  * whether it was clicked depended on which nodes moved. Swallow it here,
  * above every item, either way. The flag is cleared when the drag ends, a
  * frame after the release's click, or on the next press. Clicks with no
  * pointer press behind them (detail 0, e.g. keyboard) are left alone.
  */
  onPointerDownCapture = () => {
    this.context.hasReordered.current = false;
  };
  onClickCapture = event => {
    if (this.context.hasReordered.current && event.detail) {
      this.context.hasReordered.current = false;
      event.stopPropagation();
      event.preventDefault();
    }
  };
  willDestroy() {
    super.willDestroy();
    this.context.isDestroyed = true;
    this.context.groupRef.current = null;
  }
  static {
    setComponentTemplate(precompileTemplate("{{#let (element this.tag) as |Tag|}}\n  <Tag ...attributes {{motionModifier __props=this.motionProps}} {{!-- eslint-disable-next-line ember/template-no-pointer-down-event-binding -- a new press clears the reorder flag before its click --}} {{on \"pointerdown\" this.onPointerDownCapture capture=true}} {{on \"click\" this.onClickCapture capture=true}} {{this.didRender @values}}>{{this.block.start}}{{yield}}{{this.block.end}}</Tag>\n{{/let}}", {
      strictMode: true,
      scope: () => ({
        element,
        motionModifier,
        on
      })
    }), this);
  }
}

export { ReorderGroup as default };
//# sourceMappingURL=reorder-group.js.map

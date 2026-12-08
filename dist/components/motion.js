import Component from '@glimmer/component';
import { element } from 'ember-element-helper';
import { motionModifier } from '../-private/motion-modifier.js';
import { precompileTemplate } from '@ember/template-compilation';
import { setComponentTemplate } from '@ember/component';

/**
 * Renders an element animated by Motion.
 *
 * ```gjs
 * <Motion @tag="li" @animate={{hash opacity=1}} />
 * ```
 */
class Motion extends Component {
  get tag() {
    return this.args.tag ?? this.args.as ?? 'div';
  }
  static {
    setComponentTemplate(precompileTemplate("{{#let (element this.tag) as |Tag|}}\n  <Tag {{motionModifier __props=this.args}} ...attributes>{{yield}}</Tag>\n{{/let}}", {
      strictMode: true,
      scope: () => ({
        element,
        motionModifier
      })
    }), this);
  }
}

export { Motion as default };
//# sourceMappingURL=motion.js.map

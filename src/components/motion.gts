import Component from '@glimmer/component';
import { element } from 'ember-element-helper';
import { motionModifier } from '../-private/motion-modifier.ts';
import type { MotionProps } from '../-private/types.ts';

export interface MotionSignature<E extends Element = Element> {
  Element: E;
  Args: MotionProps & {
    /** The element to render. Defaults to `div`. */
    tag?: string;
    /** Alias of `@tag`. */
    as?: string;
  };
  Blocks: { default: [] };
}

/**
 * Renders an element animated by Motion.
 *
 * ```gjs
 * <Motion @tag="li" @animate={{hash opacity=1}} />
 * ```
 */
export default class Motion extends Component<MotionSignature> {
  get tag(): string {
    return (
      (this.args.tag as string | undefined) ??
      (this.args.as as string | undefined) ??
      'div'
    );
  }

  <template>
    {{#let (element this.tag) as |Tag|}}
      <Tag {{motionModifier __props=this.args}} ...attributes>{{yield}}</Tag>
    {{/let}}
  </template>
}

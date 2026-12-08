import type { ModifierLike } from '@glint/template';
import { asMotionModifier } from './modifier.ts';
import type { MotionProps } from './types.ts';

export type MotionModifierSignature = {
  Element: Element;
  Args: { Named: MotionProps };
};

/**
 * The internal modifier used by `<Motion>` and `<motion.*>`.
 */
export const motionModifier = asMotionModifier({}) as unknown as ModifierLike<
  MotionModifierSignature & { Args: { Named: { __props?: unknown } } }
>;

import Component from '@glimmer/component';
import type { MotionProps } from '../-private/types.ts';
export interface MotionSignature<E extends Element = Element> {
    Element: E;
    Args: MotionProps & {
        /** The element to render. Defaults to `div`. */
        tag?: string;
        /** Alias of `@tag`. */
        as?: string;
    };
    Blocks: {
        default: [];
    };
}
/**
 * Renders an element animated by Motion.
 *
 * ```gjs
 * <Motion @tag="li" @animate={{hash opacity=1}} />
 * ```
 */
export default class Motion extends Component<MotionSignature> {
    get tag(): string;
}
//# sourceMappingURL=motion.d.ts.map
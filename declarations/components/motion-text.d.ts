import Component from '@glimmer/component';
import type { MotionValue } from 'motion-dom';
export interface MotionTextSignature {
    Args: {
        /** The motion value to render. */
        value: MotionValue<any>;
    };
}
/**
 * Renders a motion value as text, updating it outside of Glimmer's render
 * cycle, like rendering a motion value as a child in Motion for React.
 *
 * ```gjs
 * <MotionText @value={{this.count}} />
 * ```
 */
export default class MotionText extends Component<MotionTextSignature> {
    node: Text | undefined;
    private subscribed?;
    private unsubscribe?;
    get text(): string | Text;
    willDestroy(): void;
}
//# sourceMappingURL=motion-text.d.ts.map
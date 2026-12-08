import Component from '@glimmer/component';
import type Owner from '@ember/owner';
import type { ReducedMotionConfig, Transition } from 'motion-dom';
import { ContextBlock } from '../-private/context.ts';
import type { MotionConfigValue } from '../-private/config.ts';
export interface MotionConfigSignature {
    Args: MotionConfigValue & {
        transition?: Transition;
        reducedMotion?: ReducedMotionConfig;
    };
    Blocks: {
        default: [];
    };
}
/**
 * Sets configuration for every motion element inside it.
 *
 * ```gjs
 * <MotionConfig @transition={{hash duration=0.3}} @reducedMotion="user">
 *   ...
 * </MotionConfig>
 * ```
 */
export default class MotionConfig extends Component<MotionConfigSignature> {
    block: ContextBlock<"config", MotionConfigValue>;
    constructor(owner: Owner, args: MotionConfigSignature['Args']);
}
//# sourceMappingURL=motion-config.d.ts.map
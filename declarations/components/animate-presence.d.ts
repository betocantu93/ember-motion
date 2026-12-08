import Component from '@glimmer/component';
import { Presence, type PresenceMode } from '../-private/presence.ts';
export interface AnimatePresenceSignature {
    Args: {
        /** Set to `false` to skip the initial animation of children present on first render. */
        initial?: boolean;
        /** Passed to the dynamic `exit` variants of exiting children. */
        custom?: unknown;
        /** `"sync"` (default), `"wait"` or `"popLayout"`. */
        mode?: PresenceMode;
        /** Called once every exiting child has finished animating out. */
        onExitComplete?: () => void;
        /** In `popLayout` mode, which edge exiting elements stay anchored to. */
        anchorX?: 'left' | 'right';
        anchorY?: 'top' | 'bottom';
        /**
         * When this `<AnimatePresence>` is removed by a parent
         * `<AnimatePresence>`, run its children's exits too.
         */
        propagate?: boolean;
    };
    Blocks: {
        default: [];
    };
}
/**
 * Animates elements as they're removed from the DOM.
 *
 * ```gjs
 * <AnimatePresence>
 *   {{#if this.isVisible}}
 *     <motion.div @exit={{hash opacity=0}} />
 *   {{/if}}
 * </AnimatePresence>
 * ```
 */
export default class AnimatePresence extends Component<AnimatePresenceSignature> {
    presence: Presence;
    willDestroy(): void;
}
//# sourceMappingURL=animate-presence.d.ts.map
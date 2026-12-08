import type { ComponentLike, ModifierLike } from '@glint/template';
import { type MotionSignature } from '../components/motion';
import type { MotionModifierSignature } from './motion-modifier.ts';
type HTMLTags = HTMLElementTagNameMap;
type SVGTags = Omit<SVGElementTagNameMap, keyof HTMLTags>;
export type MotionComponents = {
    [K in keyof HTMLTags]: ComponentLike<Omit<MotionSignature<HTMLTags[K]>, 'Args'> & {
        Element: HTMLTags[K];
        Args: Omit<MotionSignature['Args'], 'tag'>;
    }>;
} & {
    [K in keyof SVGTags]: ComponentLike<Omit<MotionSignature<SVGTags[K]>, 'Args'> & {
        Element: SVGTags[K];
        Args: Omit<MotionSignature['Args'], 'tag'>;
    }>;
};
export type MotionNamespace = MotionComponents & ModifierLike<MotionModifierSignature>;
/**
 * `motion` is both a namespace of components and a modifier:
 *
 * ```gjs
 * <motion.div @animate={{hash x=100}} />
 * <div {{motion animate=(hash x=100)}}></div>
 * ```
 */
export declare const motion: MotionNamespace;
export {};
//# sourceMappingURL=motion-namespace.d.ts.map
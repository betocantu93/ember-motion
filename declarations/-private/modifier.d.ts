import type { MotionProps } from './types.ts';
type Named = Record<string, unknown>;
/**
 * Read every arg (consuming its tracked state) into a plain props object.
 */
export declare function readProps(named: Named): MotionProps;
/**
 * Make `target` usable as the `{{motion}}` modifier.
 */
export declare function asMotionModifier<T extends object>(target: T): T;
export {};
//# sourceMappingURL=modifier.d.ts.map
/**
 * A press made while drag's code was on its way, for as long as it's held.
 * An element that becomes draggable when the code arrives starts dragging
 * from it, as it would have had the code been there.
 */
export declare let earlyPress: PointerEvent | undefined;
/**
 * Keep the latest press until the returned function is called.
 */
export declare function watchEarlyPresses(): () => void;
//# sourceMappingURL=early-press.d.ts.map
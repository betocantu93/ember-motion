import type { PresenceContextProps } from 'motion-dom';
import type { Presence, PresenceChild, PresenceListener, PresenceMember } from './presence.ts';
export type SafeToRemove = () => void;
export interface UsePresenceOptions {
    /**
     * Hold the element on screen while it exits, until `safeToRemove` is
     * called. Defaults to `true`; `useIsPresent` sets it to `false`.
     */
    subscribe?: boolean;
    /**
     * Called when the element starts to exit. If it returns a promise, the
     * element is removed once it settles; otherwise call `safeToRemove`.
     */
    onExit?: (element: Element, safeToRemove: SafeToRemove) => void | Promise<unknown>;
}
export declare class PresenceHandle implements PresenceListener, PresenceMember {
    /** `false` once the element has started to exit. */
    isPresent: boolean;
    /**
     * While exiting, call this to let `<AnimatePresence>` remove the element.
     * `null` while present (or when not subscribed), as in React.
     */
    safeToRemove: SafeToRemove | null;
    readonly id: string;
    readonly options: UsePresenceOptions;
    element: Element | null;
    presence?: Presence;
    presenceChild?: PresenceChild;
    private unregister?;
    private isDone;
    constructor(options?: UsePresenceOptions);
    get subscribe(): boolean;
    /**
     * The `custom` value of the enclosing `<AnimatePresence>`, like React's
     * `usePresenceData`. `undefined` outside one.
     */
    get custom(): unknown;
    /** @internal */
    attach(element: Element): void;
    /** @internal Called by the presence child as it starts to exit. */
    exit(context: PresenceContextProps): void;
    /** @internal The modifier was torn down. */
    detach(): void;
    /** @internal */
    destroy(): void;
}
/**
 * A `PresenceHandle`, typed so Glint accepts it in modifier position.
 */
export type PresenceModifier = PresenceHandle & ((element: Element) => void);
/**
 * Port of React's `usePresence`: lets a component outside of `motion`
 * delay its removal from `<AnimatePresence>` until it's ready.
 */
export declare function usePresence(options?: UsePresenceOptions): PresenceModifier;
/**
 * Port of React's `useIsPresent`: tracks whether the element is present
 * without holding up its removal.
 */
export declare function useIsPresent(): PresenceModifier;
/**
 * Port of React's `usePresenceData`: a handle whose `custom` is the
 * enclosing `<AnimatePresence @custom>`.
 */
export declare const usePresenceData: typeof useIsPresent;
//# sourceMappingURL=use-presence.d.ts.map
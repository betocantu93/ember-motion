/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
type IntersectionHandler = (entry: IntersectionObserverEntry) => void;
/**
 * An element's handler, or its handlers once there's more than one, so
 * the usual single handler costs no Set.
 */
type ElementHandlers = IntersectionHandler | Set<IntersectionHandler>;
export interface SharedObserver {
    observer: IntersectionObserver;
    handlers: WeakMap<Element, ElementHandlers>;
}
export declare function getObserver({ root, ...options }: IntersectionObserverInit): SharedObserver;
export declare function observe({ observer, handlers }: SharedObserver, element: Element, handler: IntersectionHandler): void;
export declare function unobserve({ observer, handlers }: SharedObserver, element: Element, handler: IntersectionHandler): void;
export declare function observeIntersection(element: Element, options: IntersectionObserverInit, handler: IntersectionHandler): () => void;
export {};
//# sourceMappingURL=observers.d.ts.map
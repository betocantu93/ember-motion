/**
 * Context for ember-motion.
 *
 * React and Vue pass Motion's configuration down the component tree with
 * context. Glimmer has no context API that reaches modifiers, so ember-motion
 * uses the DOM instead: a provider (`<MotionConfig>`, `<AnimatePresence>`,
 * `<LayoutGroup>`, `<Reorder.Group>`) renders a pair of empty comment nodes
 * around its block. An element finds the providers it lives in by walking
 * backwards through its previous siblings and up through its ancestors,
 * skipping over any provider block that has already been closed.
 *
 * Comments are invisible to layout and CSS selectors, so this doesn't change
 * how the provider's children render.
 */
export type ContextKind = 'config' | 'presence' | 'layoutGroup' | 'reorder';
export declare class ContextBlock<K extends ContextKind, V> {
    readonly kind: K;
    readonly start: Comment | undefined;
    readonly end: Comment | undefined;
    value: V;
    constructor(kind: K, value: V);
    /**
     * The element that holds this block's content.
     */
    get container(): Node | null;
    get isConnected(): boolean;
    /**
     * Whether `node` sits directly in this block, between its markers.
     */
    containsChild(node: Node): boolean;
    /**
     * The direct child of this block that contains `node`.
     */
    childContaining(node: Node): Node | null;
}
/**
 * Find every provider block that `node` lives in, closest first.
 */
export declare function findBlocks(node: Node, kind?: ContextKind): ContextBlock<ContextKind, unknown>[];
export declare function findBlock<V>(node: Node, kind: ContextKind): ContextBlock<ContextKind, V> | undefined;
//# sourceMappingURL=context.d.ts.map
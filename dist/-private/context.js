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

const startMarkers = new WeakMap();
const endMarkers = new WeakMap();
class ContextBlock {
  kind;
  start;
  end;
  value;
  constructor(kind, value) {
    this.kind = kind;
    this.value = value;
    if (typeof document !== 'undefined') {
      this.start = document.createComment(`motion:${kind}`);
      this.end = document.createComment(`/motion:${kind}`);
      startMarkers.set(this.start, this);
      endMarkers.set(this.end, this);
    }
  }

  /**
   * The element that holds this block's content.
   */
  get container() {
    return this.start?.parentNode ?? null;
  }
  get isConnected() {
    return Boolean(this.start?.isConnected);
  }

  /**
   * Whether `node` sits directly in this block, between its markers.
   */
  containsChild(node) {
    if (!this.start || node.parentNode !== this.start.parentNode) return false;
    let sibling = this.start.nextSibling;
    while (sibling && sibling !== this.end) {
      if (sibling === node) return true;
      sibling = sibling.nextSibling;
    }
    return false;
  }

  /**
   * The direct child of this block that contains `node`.
   */
  childContaining(node) {
    const container = this.container;
    if (!container) return null;
    let current = node;
    while (current && current.parentNode !== container) {
      current = current.parentNode;
    }
    return current && this.containsChild(current) ? current : null;
  }
}

/**
 * Find every provider block that `node` lives in, closest first.
 */
function findBlocks(node, kind) {
  const found = [];
  let current = node;
  while (current) {
    let sibling = current.previousSibling;
    while (sibling) {
      if (sibling.nodeType === 8 /* COMMENT_NODE */) {
        const closed = endMarkers.get(sibling);
        if (closed?.start) {
          // A block that closed before us: jump over it.
          sibling = closed.start.previousSibling;
          continue;
        }
        const open = startMarkers.get(sibling);
        if (open && (!kind || open.kind === kind)) found.push(open);
      }
      sibling = sibling.previousSibling;
    }
    current = current.parentNode;
  }
  return found;
}
function findBlock(node, kind) {
  return findBlocks(node, kind)[0];
}

export { ContextBlock, findBlock, findBlocks };
//# sourceMappingURL=context.js.map

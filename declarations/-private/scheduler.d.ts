type Task = () => void;
export declare function setFlushHandler(handler: Task): void;
/**
 * Run the batched motion work at the end of this render.
 */
export declare function requestFlush(): void;
/**
 * Run `task` once, after the next flush.
 */
export declare function afterFlush(task: Task): void;
/**
 * Register a task that runs in every run loop, before Glimmer renders.
 * Returns a function that unregisters it.
 */
export declare function addBeforeRender(task: Task): () => boolean;
export {};
//# sourceMappingURL=scheduler.d.ts.map
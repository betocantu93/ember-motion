import { schedule, _backburner } from '@ember/runloop';

/**
 * Ember's equivalent of React's commit phases for Motion.
 *
 * - Modifiers install child-first and before their parents exist, so new
 *   motion elements are batched and set up together in `afterRender`, parents
 *   first, still before the browser paints.
 * - Layout animations need a measurement taken *before* the DOM changes
 *   (React's getSnapshotBeforeUpdate). At the start of every run loop that
 *   has layout elements mounted, a snapshot is scheduled into the `actions`
 *   queue, which flushes ahead of Glimmer's re-render in `render`. After rendering, the projection tree
 *   is told the update is done, and animates whatever moved.
 */
/* eslint-disable ember/no-runloop -- this module is the bridge between Motion and Ember's run loop queues */
const flushTasks = new Set();
const beforeRenderTasks = new Set();
let isFlushScheduled = false;
let isListening = false;
let snapshotScheduledFor = null;
let flushHandler = () => {};
function setFlushHandler(handler) {
  flushHandler = handler;
}
function runFlush() {
  isFlushScheduled = false;
  flushHandler();
  for (const task of [...flushTasks]) {
    flushTasks.delete(task);
    task();
  }
}

/**
 * Run the batched motion work at the end of this render.
 */
function requestFlush() {
  if (isFlushScheduled) return;
  isFlushScheduled = true;
  schedule('afterRender', runFlush);
}

/**
 * Run `task` once, after the next flush.
 */
function afterFlush(task) {
  flushTasks.add(task);
  requestFlush();
}
function runBeforeRender() {
  for (const task of beforeRenderTasks) task();
}
function onRunLoopBegin(instance) {
  if (!beforeRenderTasks.size || snapshotScheduledFor === instance) return;
  snapshotScheduledFor = instance;
  // Ember's own `begin` listener queues the re-render into `render` before
  // this one runs, so measure in `actions`, which always flushes first.
  schedule('actions', runBeforeRender);
}

/**
 * Register a task that runs in every run loop, before Glimmer renders.
 * Returns a function that unregisters it.
 */
function addBeforeRender(task) {
  beforeRenderTasks.add(task);
  if (!isListening) {
    isListening = true;
    _backburner.on('begin', onRunLoopBegin);
  }
  return () => beforeRenderTasks.delete(task);
}

export { addBeforeRender, afterFlush, requestFlush, setFlushHandler };
//# sourceMappingURL=scheduler.js.map

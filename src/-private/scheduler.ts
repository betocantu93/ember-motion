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
import { _backburner, schedule } from '@ember/runloop';

type Task = () => void;

const flushTasks = new Set<Task>();
const beforeRenderTasks = new Set<Task>();

let isFlushScheduled = false;
let isListening = false;
let snapshotScheduledFor: unknown = null;

let flushHandler: Task = () => {};

export function setFlushHandler(handler: Task) {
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
export function requestFlush() {
  if (isFlushScheduled) return;
  isFlushScheduled = true;
  schedule('afterRender', runFlush);
}

/**
 * Run `task` once, after the next flush.
 */
export function afterFlush(task: Task) {
  flushTasks.add(task);
  requestFlush();
}

function runBeforeRender() {
  for (const task of beforeRenderTasks) task();
}

function onRunLoopBegin(instance: unknown) {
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
export function addBeforeRender(task: Task) {
  beforeRenderTasks.add(task);
  if (!isListening) {
    isListening = true;
    (
      _backburner as unknown as {
        on(event: string, cb: (instance: unknown) => void): void;
      }
    ).on('begin', onRunLoopBegin);
  }
  return () => beforeRenderTasks.delete(task);
}

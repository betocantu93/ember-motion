/**
 * Test utilities for the ported motion component suites.
 *
 * Ported from framer-motion's `src/jest.setup.tsx` and
 * `src/gestures/__tests__/utils.ts` (MIT). These run in real Chrome, so
 * pointer events are real `PointerEvent`s and frames are real frames.
 */
import { settled } from '@ember/test-helpers';
import { frame, frameData, microtask, processFrame } from 'motion-dom';
import { MotionGlobalConfig } from 'motion-utils';

export function nextFrame() {
  return new Promise<void>((resolve) => {
    frame.postRender(() => resolve());
  });
}

export async function frames(n = 2) {
  for (let i = 0; i < n; i++) await nextFrame();
}

export function nextMicrotask() {
  return new Promise<void>((resolve) => {
    microtask.postRender(() => resolve());
  });
}

export const wait = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));

/**
 * Switch to a manual clock, then advance it by `duration` ms, processing a
 * frame every `frameDuration` ms and letting Ember settle between frames.
 * Reset with `resetManualTiming()` (done by `setupManualTiming`).
 */
export async function stepFrames(duration: number, frameDuration = 1000 / 60) {
  MotionGlobalConfig.useManualTiming = true;
  const end = frameData.timestamp + duration;
  let timestamp = frameData.timestamp;
  while (timestamp < end) {
    timestamp = Math.min(timestamp + frameDuration, end);
    processFrame(timestamp);
    await settled();
  }
}

/**
 * Reset `MotionGlobalConfig.useManualTiming` after each test, as
 * framer-motion's suites do in `afterEach`.
 */
export function setupManualTiming(hooks: NestedHooks) {
  hooks.afterEach(function () {
    MotionGlobalConfig.useManualTiming = false;
  });
}

function pointer(type: string, init: PointerEventInit = {}) {
  return new PointerEvent(type, {
    bubbles: type !== 'pointerenter' && type !== 'pointerleave',
    cancelable: true,
    composed: true,
    isPrimary: true,
    pointerId: 1,
    pointerType: 'mouse',
    button: 0,
    ...init,
  });
}

export async function pointerEnter(element: Element, init?: PointerEventInit) {
  // Buttonless pointer event, as for a hovering mouse
  element.dispatchEvent(pointer('pointerenter', { button: -1, ...init }));
  await settled();
}

export async function pointerLeave(element: Element, init?: PointerEventInit) {
  element.dispatchEvent(pointer('pointerleave', { button: -1, ...init }));
  await settled();
}

export async function pointerDown(element: Element, init?: PointerEventInit) {
  element.dispatchEvent(pointer('pointerdown', init));
  await settled();
}

export async function pointerUp(element: Element, init?: PointerEventInit) {
  element.dispatchEvent(pointer('pointerup', init));
  await settled();
}

export async function pointerMove(element: Element, init?: PointerEventInit) {
  element.dispatchEvent(pointer('pointermove', init));
  await settled();
}

export async function pointerCancel(element: Element, init?: PointerEventInit) {
  element.dispatchEvent(pointer('pointercancel', init));
  await settled();
}

export function byTestId<E extends Element = HTMLElement>(id: string): E {
  const element = document.querySelector(`[data-testid="${id}"]`);
  if (!element) throw new Error(`No element with data-testid="${id}"`);
  return element as unknown as E;
}

/**
 * A counting spy, standing in for `jest.fn()`.
 */
export function spy<A extends unknown[] = unknown[]>() {
  const calls: A[] = [];
  const fn = (...args: A) => {
    calls.push(args);
  };
  return Object.assign(fn, { calls });
}

/**
 * A promise with its resolve function, for callbacks passed to templates.
 */
export function deferred<T = unknown>() {
  let resolve!: (value: T) => void;
  const promise = new Promise<T>((r) => (resolve = r));
  return { promise, resolve };
}

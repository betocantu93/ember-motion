/**
 * Pointer, keyboard and frame helpers for the gesture, drag and Reorder
 * suites. Ported from framer-motion's jest.setup.tsx,
 * src/gestures/__tests__/utils.ts and src/gestures/drag/__tests__/utils.tsx
 * (https://github.com/motiondivision/motion, MIT, Copyright (c) 2018 Framer B.V.).
 *
 * The originals stub PointerEvent in jsdom; here they're real PointerEvents
 * dispatched in Chrome. Like the originals, drags set the pointer position
 * through `<MotionConfig @transformPagePoint={{mockPagePoint}}>` rather than
 * the event's coordinates.
 */
import { settled } from '@ember/test-helpers';
import { frame, frameData, processFrame } from 'motion-dom';
import { MotionGlobalConfig } from 'motion-utils';

export type Point = { x: number; y: number };

function pointer(type: string, init: PointerEventInit = {}) {
  return new PointerEvent(type, {
    bubbles: true,
    cancelable: true,
    composed: true,
    isPrimary: true,
    pointerId: 1,
    button: 0,
    buttons: type === 'pointerup' || type === 'pointercancel' ? 0 : 1,
    ...init,
  });
}

export const pointerDown = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(pointer('pointerdown', init));
export const pointerUp = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(pointer('pointerup', init));
export const pointerMove = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(pointer('pointermove', init));
export const pointerCancel = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(pointer('pointercancel', init));

/** Buttonless mouse events, as a real hover sends. */
export const pointerEnter = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(
    new PointerEvent('pointerenter', {
      pointerType: 'mouse',
      button: -1,
      isPrimary: true,
      ...init,
    }),
  );
export const pointerLeave = (element: Element, init?: PointerEventInit) =>
  element.dispatchEvent(
    new PointerEvent('pointerleave', {
      pointerType: 'mouse',
      button: -1,
      isPrimary: true,
      ...init,
    }),
  );

export function nextFrame() {
  return new Promise<void>((resolve) => frame.postRender(() => resolve()));
}

export const sleep = (ms: number) =>
  new Promise((resolve) => setTimeout(resolve, ms));

/**
 * Run each test in the module on a manual clock. Frames from
 * requestAnimationFrame still fire but don't advance time.
 */
export function withManualFrames(hooks: NestedHooks) {
  hooks.beforeEach(() => {
    MotionGlobalConfig.useManualTiming = true;
  });
  hooks.afterEach(() => {
    MotionGlobalConfig.useManualTiming = false;
  });
}

/**
 * Switch to a manual clock, then advance it by `duration` ms, processing a
 * frame every `frameDuration` ms, letting Ember render between frames.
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

export type Deferred<T> = {
  promise: Promise<T>;
  resolve: unknown extends T ? () => void : (value: T) => void;
};

export function deferred<T>(): Deferred<T> {
  const def = {} as Deferred<T>;
  def.promise = new Promise((resolve) => {
    def.resolve = resolve as never;
  });
  return def;
}

/**
 * A jest.fn() stand-in.
 */
export interface Spy<A extends unknown[] = any[], R = unknown> {
  (...args: A): R;
  calls: A[];
  readonly callCount: number;
  readonly lastCall: A | undefined;
  reset(): void;
}

export function spy<A extends unknown[] = any[], R = unknown>(
  impl?: (...args: A) => R,
): Spy<A, R> {
  const fn = ((...args: A) => {
    fn.calls.push(args);
    return impl?.(...args) as R;
  }) as Spy<A, R>;
  fn.calls = [];
  Object.defineProperty(fn, 'callCount', { get: () => fn.calls.length });
  Object.defineProperty(fn, 'lastCall', {
    get: () => fn.calls[fn.calls.length - 1],
  });
  fn.reset = () => (fn.calls = []);
  return fn;
}

/* -------------------------------------------------------------------- */
/* Drag                                                                 */
/* -------------------------------------------------------------------- */

const pos: Point = { x: 0, y: 0 };

/**
 * Pass to `<MotionConfig @transformPagePoint=...>`: every pointer event is
 * read at the point the current `drag()` has moved to. framer-motion's
 * MockDrag.
 */
export const mockPagePoint = () => pos;

export const dragFrame = {
  postRender: () => new Promise((resolve) => frame.postRender(resolve)),
};

/**
 * Press `element` (or `triggerElement`), then `.to(x, y)` moves the pointer
 * and waits a frame (and for Ember to render), `.end()` releases it.
 *
 * The events also carry the point as their coordinates, so drags work
 * without `mockPagePoint` too, which would collapse measured layouts (that
 * go through transformPagePoint) to a point.
 */
export const drag = (element: Element, triggerElement?: Element) => {
  pos.x = 0;
  pos.y = 0;
  const at = () => ({ clientX: pos.x, clientY: pos.y });
  pointerDown(triggerElement || element, at());
  let isPressed = true;

  const controls = {
    to: async (x: number, y: number) => {
      /**
       * Motion reads one time for each synchronous block, so a move sent in
       * the same tick as the press would have no velocity. A real move always
       * comes some time after the press.
       */
      if (isPressed) {
        isPressed = false;
        await sleep(1);
      }
      pos.x = x;
      pos.y = y;
      pointerMove(document.body, at());
      await dragFrame.postRender();
      await settled();
      return controls;
    },
    end: () => {
      pointerUp(element, at());
    },
  };

  return controls;
};

/* -------------------------------------------------------------------- */
/* Keyboard                                                             */
/* -------------------------------------------------------------------- */

/**
 * Dispatch a keydown. Returns whether it was left to the browser (not
 * prevented), as testing-library's fireEvent does.
 */
export function keyDown(
  element: Element,
  key: string,
  init: KeyboardEventInit = {},
) {
  return element.dispatchEvent(
    new KeyboardEvent('keydown', {
      key,
      bubbles: true,
      cancelable: true,
      ...init,
    }),
  );
}

/* -------------------------------------------------------------------- */
/* Layout                                                               */
/* -------------------------------------------------------------------- */

/**
 * ember-qunit docks the test container in a corner at half scale. Tests that
 * read real layout run it full screen at scale 1, at the viewport's top
 * left, so boxes measure as they're styled.
 */
export function setupFullScreenContainer(hooks: NestedHooks) {
  hooks.beforeEach(() => {
    document
      .getElementById('ember-testing-container')
      ?.classList.add('ember-testing-container-full-screen');
  });
  hooks.afterEach(() => {
    document
      .getElementById('ember-testing-container')
      ?.classList.remove('ember-testing-container-full-screen');
  });
}

export function keyUp(
  element: Element,
  key: string,
  init: KeyboardEventInit = {},
) {
  return element.dispatchEvent(
    new KeyboardEvent('keyup', {
      key,
      bubbles: true,
      cancelable: true,
      ...init,
    }),
  );
}

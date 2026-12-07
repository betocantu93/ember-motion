/**
 * Helpers for the ported hook suites.
 *
 * Ported from framer-motion's `gestures/__tests__/utils.ts` and
 * `animation/animators/__tests__/utils.ts` (MIT, Copyright (c) 2018 Framer B.V.).
 */
import { settled } from '@ember/test-helpers';
import { frame, frameData, processFrame, time } from 'motion-dom';
import { MotionGlobalConfig } from 'motion-utils';

/** Resolves after Motion's next frame has rendered. */
export const nextFrame = () =>
  new Promise<void>((resolve) => frame.postRender(() => resolve()));

export const nextMicrotask = () =>
  new Promise<void>((resolve) => queueMicrotask(resolve));

export const wait = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));

/**
 * The first change subscriber is stored on the value directly and only a
 * second creates a SubscriptionManager, so count both. Private API.
 */
export const countChangeSubscribers = (value: unknown) => {
  const v = value as {
    changeSubscriber?: unknown;
    events?: { change?: { getSize(): number } };
  };
  return (v.changeSubscriber ? 1 : 0) + (v.events?.change?.getSize() ?? 0);
};

/**
 * A driver that runs an animation synchronously in fixed steps, so its
 * output can be compared exactly.
 */
export const syncDriver = (interval = 10) => {
  time.set(0);

  const driver = (update: (v: number) => void) => {
    let isRunning = true;
    let elapsed = 0;

    frameData.isProcessing = true;
    frameData.delta = interval;
    frameData.timestamp = elapsed;

    return {
      start: () => {
        isRunning = true;
        setTimeout(() => {
          time.set(elapsed);
          update(elapsed);
          while (isRunning) {
            elapsed += interval;
            time.set(elapsed);
            update(elapsed);
          }
        }, 0);
      },
      stop: () => {
        frameData.isProcessing = false;
        isRunning = false;
      },
      now: () => elapsed,
    };
  };

  return driver;
};

/** The element's inline `transform`, treating an empty one as `none`. */
export const transformOf = (element: Element | null) =>
  (element as HTMLElement | null)?.style.transform || 'none';

/**
 * `syncDriver` marks Motion's frame as processing until its animation
 * stops. Reset that after each test so it can't leak into later suites.
 */
export function setupSyncDriver(hooks: NestedHooks) {
  hooks.afterEach(() => {
    frameData.isProcessing = false;
  });
}

/**
 * Switch to a manual clock, then advance it by `duration` ms, processing a
 * frame every `frameDuration` ms and letting Ember settle between frames.
 * Reset `MotionGlobalConfig.useManualTiming` after the test.
 */
export const stepFrames = async (
  duration: number,
  frameDuration = 1000 / 60,
) => {
  MotionGlobalConfig.useManualTiming = true;
  const end = frameData.timestamp + duration;
  let timestamp = frameData.timestamp;
  while (timestamp < end) {
    timestamp = Math.min(timestamp + frameDuration, end);
    processFrame(timestamp);
    await settled();
  }
};

declare module '@ember/test-helpers' {
  /**
   * Rendering tests (`setupRenderingTest`) have the rendered root element
   * as `this.element`.
   */
  interface TestContext {
    element: Element;
  }
}

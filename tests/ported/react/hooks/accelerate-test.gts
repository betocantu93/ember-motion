// Ported from framer-motion/src/motion/__tests__/accelerate.test.tsx (MIT)
//
// A motion value with `accelerate` (as made by `useScroll`) is played by a
// WAAPI animation that its factory links to a timeline. As in the original,
// `Element.prototype.animate` is replaced with a stub for these tests.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import {
  bindAccelerate,
  motionValue,
  supportsFlags,
  type AnimationPlaybackControls,
  type TimelineWithFallback,
} from 'motion-dom';
import { motion } from 'ember-motion';

/** A minimal stand-in for jest.fn(). */
function fn<A extends unknown[] = unknown[], R = unknown>(
  impl?: (...args: A) => R,
) {
  const mock = ((...args: A) => {
    mock.calls.push(args);
    return mock.returnValue !== undefined ? mock.returnValue : impl?.(...args);
  }) as ((...args: A) => R) & { calls: A[]; returnValue?: R };
  mock.calls = [];
  return mock;
}

interface FakeWaapi {
  cancel: ReturnType<typeof fn>;
  pause: ReturnType<typeof fn>;
  play: ReturnType<typeof fn>;
  effect: {
    getComputedTiming: () => { duration: number };
    updateTiming: ReturnType<typeof fn>;
  };
  timeline?: unknown;
  onfinish?: (() => void) | null;
  currentTime?: number;
}

module('ported(react) hooks | accelerated motion values', function (hooks) {
  setupRenderingTest(hooks);

  let waapi: FakeWaapi;
  let controls: AnimationPlaybackControls;
  let cleanup: ReturnType<typeof fn>;
  let animateCalls: [
    Keyframe[] | PropertyIndexedKeyframes,
    KeyframeAnimationOptions,
  ][];
  let element: HTMLElement;
  let unmount: () => Promise<void>;
  const realAnimate = Element.prototype.animate;

  class Show {
    @tracked show = true;
  }

  hooks.beforeEach(async function () {
    animateCalls = [];
    Element.prototype.animate = function (
      keyframes: Keyframe[] | PropertyIndexedKeyframes,
      options: KeyframeAnimationOptions,
    ) {
      animateCalls.push([keyframes, options]);
      waapi = {
        cancel: fn(),
        pause: fn(),
        play: fn(),
        effect: {
          getComputedTiming: () => ({ duration: 1000 }),
          updateTiming: fn(),
        },
      };
      return waapi as unknown as Animation;
    };

    cleanup = fn();
    const opacity = motionValue(0);
    opacity.accelerate = {
      bind: bindAccelerate,
      factory: (animation: AnimationPlaybackControls) => {
        controls = animation;
        return cleanup;
      },
      times: [0, 1],
      keyframes: [0.25, 0.75],
      ease: (v: number) => v,
      duration: 1,
    };

    const state = new Show();
    await render(
      <template>
        {{#if state.show}}<motion.div @style={{hash opacity=opacity}} />{{/if}}
      </template>,
    );
    element = this.element.firstElementChild as HTMLElement;
    unmount = async () => {
      state.show = false;
      await settled();
    };
  });

  hooks.afterEach(function () {
    supportsFlags.scrollTimeline = undefined;
    Element.prototype.animate = realAnimate;
  });

  const timelineWith = (timeline: TimelineWithFallback['timeline']) => ({
    timeline,
    onAttach: fn(),
    observe: fn<[AnimationPlaybackControls], () => void>(() => () => {}),
  });

  test('starts a WAAPI animation of the value', function (assert) {
    const [keyframes, options] = animateCalls[animateCalls.length - 1]!;
    assert.deepEqual(keyframes, { opacity: [0.25, 0.75], offset: [0, 1] });
    assert.strictEqual(options.duration, 1000);
    assert.strictEqual(options.fill, 'both');
    assert.strictEqual(typeof options.easing, 'string');
  });

  test('links it to a native timeline', function (assert) {
    supportsFlags.scrollTimeline = true;
    const timeline = {} as never;
    const options = timelineWith(timeline);

    controls.attachTimeline(options);

    assert.strictEqual(waapi.timeline, timeline);
    assert.strictEqual(waapi.onfinish, null);
    assert.deepEqual(options.onAttach.calls, [[waapi]]);
    assert.strictEqual(options.observe.calls.length, 0);
  });

  test('is observed from JS without a native timeline', function (assert) {
    supportsFlags.scrollTimeline = false;
    const options = timelineWith({} as never);
    const stop = () => {};
    options.observe.returnValue = stop;

    assert.strictEqual(controls.attachTimeline(options as never), stop);

    assert.strictEqual(waapi.timeline, undefined);
    assert.strictEqual(waapi.onfinish, null);
    assert.strictEqual(options.onAttach.calls.length, 0);
    assert.strictEqual(options.observe.calls.length, 1);

    // What an observer does with the animation it's given.
    const observed = options.observe.calls[0]![0];
    observed.pause();
    assert.strictEqual(waapi.pause.calls.length, 1);

    assert.strictEqual(observed.iterationDuration, 1);
    observed.time = 0.5;
    assert.strictEqual(waapi.currentTime, 500);
  });

  test('is observed from JS without a timeline', function (assert) {
    supportsFlags.scrollTimeline = true;
    const options = timelineWith(undefined);

    controls.attachTimeline(options);

    assert.strictEqual(waapi.timeline, undefined);
    assert.strictEqual(options.observe.calls.length, 1);
  });

  test("commits its end if it finishes before it's linked", function (assert) {
    waapi.onfinish!();

    assert.strictEqual(element.style.opacity, '0.75');
    assert.strictEqual(waapi.cancel.calls.length, 1);
  });

  test('is cancelled when the element unmounts', async function (assert) {
    await unmount();

    assert.strictEqual(cleanup.calls.length, 1);
    assert.strictEqual(waapi.cancel.calls.length, 1);
    assert.strictEqual(waapi.onfinish, null);
  });
});

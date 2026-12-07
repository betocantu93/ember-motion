/* eslint-disable @typescript-eslint/no-explicit-any, @typescript-eslint/no-unsafe-argument, @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-call, @typescript-eslint/no-unsafe-member-access, @typescript-eslint/no-unsafe-return, @typescript-eslint/unbound-method -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/animate-prop.test.tsx (MIT).
 *
 * React's `render` + `rerender` (for StrictMode) map to a single `render`;
 * prop changes map to a `trackedObject` and `settled()`.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import { frame, motion, MotionGlobalConfig, motionValue } from 'ember-motion';
import {
  byTestId,
  deferred,
  nextFrame,
  setupManualTiming,
  spy,
  stepFrames,
  wait,
} from './-utils.ts';

/**
 * The first change subscriber is stored on the value directly and only a
 * second creates a SubscriptionManager, so count both. Private API.
 */
const countChangeSubscribers = (value: any) =>
  (value.changeSubscriber ? 1 : 0) + (value.events?.change?.getSize() ?? 0);

/** Normalise a CSS colour the way the browser computes it. */
function cssColor(color: string) {
  const probe = document.createElement('div');
  probe.style.backgroundColor = color;
  document.body.appendChild(probe);
  const computed = getComputedStyle(probe).backgroundColor;
  probe.remove();
  return computed;
}

const transformOf = (element: Element) =>
  (element as HTMLElement).style.transform || 'none';

module('ported(react) | motion | animate prop as object', function (hooks) {
  setupRenderingTest(hooks);
  setupManualTiming(hooks);

  test('animates to set prop', async function (assert) {
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const onComplete = () => resolve(x.get());
    await render(
      <template>
        <motion.div
          @animate={{hash x=20}}
          @style={{hash x=x}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 20);
  });

  test('accepts custom transition prop', async function (assert) {
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const transition = { x: { type: 'tween', from: 10, ease: () => 0.5 } };
    const onUpdate = () => resolve(x.get());
    await render(
      <template>
        <motion.div
          @animate={{hash x=20}}
          @transition={{transition}}
          @onUpdate={{onUpdate}}
          @style={{hash x=x}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 15);
  });

  test('fires onAnimationStart when animation begins', async function (assert) {
    const onStart = spy();
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate={{hash x=20}}
          @transition={{hash type=false}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(onStart.calls.length, 1);
  });

  test('uses transition on subsequent renders', async function (assert) {
    const x = motionValue(0);
    const p = trackedObject<any>({
      animate: { x: 10, transition: { type: false } },
    });
    await render(
      <template>
        <motion.div @animate={{p.animate}} @style={{hash x=x}} />
      </template>,
    );
    p.animate = { x: 20, transition: { type: false } };
    await settled();
    p.animate = { x: 30, transition: { type: false } };
    await settled();
    await new Promise((r) => requestAnimationFrame(r));
    assert.strictEqual(x.get(), 30);
  });

  test('transition accepts manual from value', async function (assert) {
    const output: number[] = [];
    const { promise, resolve } = deferred<boolean>();
    const onUpdate = (v: { x: number }) => output.push(v.x);
    const onComplete = () => resolve(output.every((v) => v <= 50));
    await render(
      <template>
        <motion.div
          @initial={{hash x=100}}
          @animate={{hash x=50}}
          @transition={{hash from=0 ease="linear"}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    assert.true(await promise);
  });

  test('uses transitionEnd on subsequent renders', async function (assert) {
    const x = motionValue(0);
    const p = trackedObject<any>({
      animate: {
        x: 10,
        transition: { type: false },
        transitionEnd: { x: 100 },
      },
    });
    await render(
      <template>
        <motion.div @animate={{p.animate}} @style={{hash x=x}} />
      </template>,
    );
    p.animate = {
      x: 20,
      transition: { type: false },
      transitionEnd: { x: 200 },
    };
    await settled();
    p.animate = {
      x: 30,
      transition: { type: false },
      transitionEnd: { x: 300 },
    };
    await settled();
    await nextFrame();
    await nextFrame();
    assert.strictEqual(x.get(), 300);
  });

  test('animates to set prop and preserves existing initial transform props', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => setTimeout(() => resolve(undefined), 20);
    const p = trackedObject<any>({ initial: { scale: 0 } });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{p.initial}}
          @animate={{hash x=20}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    p.initial = undefined;
    await settled();
    await promise;
    assert.strictEqual(
      byTestId('el').style.transform,
      'translateX(20px) scale(0)',
    );
  });

  test('style doesnt overwrite in subsequent renders', async function (assert) {
    const history: number[] = [];
    const { promise, resolve } = deferred<boolean>();
    const onAnimationComplete = () => {
      setTimeout(() => {
        let styleHasOverridden = false;
        let prev = 0;
        for (const value of history) {
          if (value < prev) {
            styleHasOverridden = true;
            break;
          }
          prev = value;
        }
        resolve(styleHasOverridden);
      }, 20);
    };
    const p = trackedObject<any>({ rotate: 1000, onComplete: undefined });
    const onUpdate = ({ rotate }: { rotate: string }) =>
      history.push(parseFloat(rotate));
    const rotateTarget = () => `${p.rotate}deg`;
    await render(
      <template>
        <motion.div
          @animate={{hash rotate=(rotateTarget)}}
          @transition={{hash duration=0.05}}
          @style={{hash rotate="0deg"}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{p.onComplete}}
        />
      </template>,
    );
    await wait(120);
    p.rotate = 1001;
    p.onComplete = onAnimationComplete;
    await settled();
    assert.false(await promise);
  });

  test('applies custom transform', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => requestAnimationFrame(() => resolve(undefined));
    const transformTemplate = ({ x }: { x: string }, generated: string) =>
      `translateY(${x}) ${generated}`;
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash x=10}}
          @animate={{hash x=30}}
          @transition={{hash duration=0.01}}
          @transformTemplate={{transformTemplate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(
      byTestId('el').style.transform,
      'translateY(30px) translateX(30px)',
    );
  });

  test('animating between none/block fires onAnimationComplete', async function (assert) {
    const { promise, resolve } = deferred<boolean>();
    const onComplete = () => resolve(true);
    await render(
      <template>
        <motion.div
          @initial={{hash display="none"}}
          @animate={{hash display="block"}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    assert.true(await promise);
  });

  test('animate display none => block immediately switches to block', async function (assert) {
    const display = motionValue('block');
    const updates: unknown[] = [];
    const { promise, resolve } = deferred();
    const onUpdate = (latest: { display: string }) =>
      updates.push(latest.display);
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @initial={{hash display="none" opacity=0}}
          @animate={{hash display="block" opacity=1}}
          @style={{hash display=display}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(updates[0], 'block');
    assert.strictEqual(display.get(), 'block');
  });

  test('animate display block => none switches to none on animation end', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const display = motionValue('block');
    const updates: unknown[] = [];
    const atComplete: unknown[][] = [];
    const onUpdate = (latest: { display: string }) =>
      updates.push(latest.display);
    const onComplete = () =>
      atComplete.push([updates.length > 0, display.get()]);
    await render(
      <template>
        <motion.div
          @initial={{hash display="block" opacity=1}}
          @animate={{hash display="none" opacity=0}}
          @style={{hash display=display}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await stepFrames(200);
    assert.strictEqual(updates[0], 'block');
    assert.deepEqual(atComplete, [[true, 'none']]);
  });

  test('animate visibility hidden => visible immediately switches to visible', async function (assert) {
    const visibility = motionValue('visible');
    const updates: unknown[] = [];
    const { promise, resolve } = deferred();
    const onUpdate = (latest: { visibility: string }) =>
      updates.push(latest.visibility);
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @initial={{hash visibility="hidden" opacity=0}}
          @animate={{hash visibility="visible" opacity=1}}
          @style={{hash visibility=visibility}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(updates[0], 'visible');
    assert.strictEqual(visibility.get(), 'visible');
  });

  test('animate visibility visible => hidden switches to hidden on animation end', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const visibility = motionValue('hidden');
    const updates: unknown[] = [];
    const atComplete: unknown[][] = [];
    const onUpdate = (latest: { visibility: string }) =>
      updates.push(latest.visibility);
    const onComplete = () =>
      atComplete.push([updates.length > 0, visibility.get()]);
    await render(
      <template>
        <motion.div
          @initial={{hash visibility="visible" opacity=1}}
          @animate={{hash visibility="hidden" opacity=0}}
          @style={{hash visibility=visibility}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await stepFrames(200);
    assert.strictEqual(updates[0], 'visible');
    assert.deepEqual(atComplete, [[true, 'hidden']]);
  });

  test('keyframes - accepts ease as an array', async function (assert) {
    const x = motionValue(0);
    let easingCalls = 0;
    const easing = (v: number) => {
      easingCalls++;
      return v;
    };
    const animate = { x: [0, 1, 2] };
    const transition = { ease: [easing, easing], duration: 0.1 };
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate={{animate}}
          @transition={{transition}}
          @style={{hash x=x}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.ok(easingCalls > 0);
  });

  test('will switch from non-animatable value to animatable value', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{hash fontWeight=100}}
          @style={{hash fontWeight="normal"}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(getComputedStyle(byTestId('el')).fontWeight, '100');
  });

  test("doesn't animate no-op values", async function (assert) {
    let isAnimating = false;
    const transition = {
      opacity: { duration: 2, type: 'tween', velocity: 100 },
      x: { type: 'spring', velocity: 0 },
    };
    const onStart = () => (isAnimating = true);
    const onComplete = () => (isAnimating = false);
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=1 x=0}}
          @animate={{hash opacity=1 x=0}}
          @transition={{transition}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await nextFrame();
    await nextFrame();
    assert.false(isAnimating);
  });

  test("doesn't animate no-op keyframes", async function (assert) {
    let isAnimating = false;
    const animate = { opacity: [1, 1], x: [0, 0] };
    const transition = {
      opacity: { duration: 2, type: 'tween', velocity: 100 },
      x: { type: 'spring', velocity: 0 },
    };
    const onStart = () => (isAnimating = true);
    const onComplete = () => (isAnimating = false);
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=1 x=0}}
          @animate={{animate}}
          @transition={{transition}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await nextFrame();
    await nextFrame();
    assert.false(isAnimating);
  });

  test('does animate different keyframes', async function (assert) {
    let isAnimating = false;
    const animate = { opacity: [0, 1], x: [0, 1] };
    const transition = {
      opacity: { duration: 2, type: 'tween', velocity: 100 },
      x: { type: 'spring', velocity: 0 },
    };
    const onStart = () => (isAnimating = true);
    const onComplete = () => (isAnimating = false);
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=1 x=0}}
          @animate={{animate}}
          @transition={{transition}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await nextFrame();
    await nextFrame();
    assert.true(isAnimating);
  });

  test('does animate no-op values if velocity is non-zero and animation type is spring', async function (assert) {
    let isAnimating = false;
    const onStart = () => (isAnimating = true);
    const onComplete = () => (isAnimating = false);
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=1}}
          @animate={{hash
            opacity=1
            transition=(hash type="spring" velocity=100)
          }}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await new Promise<void>((resolve) =>
      frame.postRender(() => frame.postRender(() => resolve())),
    );
    assert.true(isAnimating);
  });

  test("doesn't animate zIndex", async function (assert) {
    await render(
      <template>
        <motion.div data-testid="el" @animate={{hash zIndex=100}} />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(byTestId('el').style.zIndex, '100');
  });

  test('when value is removed from animate, animates back to value originally defined in initial prop', async function (assert) {
    const p = trackedObject<any>({ animate: { opacity: 1 } });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash opacity=0}}
          @animate={{p.animate}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '1');
    p.animate = {};
    await settled();
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '0');
  });

  test('when value is removed from animate, animates back to value currently defined in initial prop', async function (assert) {
    const p = trackedObject<any>({
      initial: { opacity: 0 },
      animate: { opacity: 1 },
    });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{p.initial}}
          @animate={{p.animate}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '1');
    p.initial = { opacity: 0.5 };
    p.animate = {};
    await settled();
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '0.5');
  });

  test('when value is removed from both animate and initial, perform no animation', async function (assert) {
    const p = trackedObject<any>({
      initial: { opacity: 0 },
      animate: { opacity: 1 },
    });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{p.initial}}
          @animate={{p.animate}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '1');
    p.initial = {};
    p.animate = {};
    await settled();
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '1');
  });

  test('accepts default transition prop', async function (assert) {
    const x = motionValue(0);
    const opacity = motionValue(0);
    const { promise, resolve } = deferred<number[]>();
    const transition = {
      default: { type: false },
      x: { type: 'tween', from: 10, ease: () => 0.5 },
    };
    const onUpdate = () => frame.read(() => resolve([x.get(), opacity.get()]));
    await render(
      <template>
        <motion.div
          @animate={{hash opacity=1 x=20}}
          @transition={{transition}}
          @onUpdate={{onUpdate}}
          @style={{hash x=x opacity=opacity}}
        />
      </template>,
    );
    assert.deepEqual(await promise, [15, 1]);
  });

  test('accepts base transition settings', async function (assert) {
    const x = motionValue(0);
    const opacity = motionValue(0);
    const { promise, resolve } = deferred<number[]>();
    const transition = {
      type: false,
      duration: 1,
      x: { type: 'tween', from: 10, ease: () => 0.5 },
    };
    const onUpdate = () => frame.read(() => resolve([x.get(), opacity.get()]));
    await render(
      <template>
        <motion.div
          @animate={{hash opacity=1 x=20}}
          @transition={{transition}}
          @onUpdate={{onUpdate}}
          @style={{hash x=x opacity=opacity}}
        />
      </template>,
    );
    assert.deepEqual(await promise, [15, 1]);
  });

  test('when value is removed from animate, animate back to value read from DOM', async function (assert) {
    const p = trackedObject<any>({ animate: { opacity: 1 } });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @style={{hash opacity=0.5}}
          @animate={{p.animate}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '1');
    p.animate = {};
    await settled();
    await nextFrame();
    assert.strictEqual(getComputedStyle(byTestId('el')).opacity, '0.5');
  });

  test('respects repeatDelay prop', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const x = motionValue(0);
    const animate = { x: [0, 20] };
    const transition = {
      x: {
        type: 'tween',
        duration: 0,
        repeatDelay: 0.1,
        repeat: 1,
        repeatType: 'reverse',
      },
    };
    await render(
      <template>
        <motion.div
          @animate={{animate}}
          @transition={{transition}}
          @style={{hash x=x}}
        />
      </template>,
    );
    // 50ms in, x has jumped to 20 and is inside the 100ms repeat delay
    await stepFrames(50);
    assert.strictEqual(x.get(), 20);
  });

  const repeatCases: [string, number, number][] = [
    ['reverse', 1, 0],
    ['mirror', 1, 0],
    ['loop', 1, 20],
    ['reverse', 2, 20],
    ['mirror', 2, 20],
    ['loop', 2, 20],
  ];
  for (const [repeatType, repeat, expected] of repeatCases) {
    test(`Correctly applies final keyframe with repeatType ${repeatType} and ${
      repeat % 2 ? 'odd' : 'even'
    } numbered repeat`, async function (assert) {
      const x = motionValue(0);
      const animate = { x: [0, 20] };
      const transition = {
        x: {
          type: 'tween',
          duration: 0.1,
          repeatDelay: 0.1,
          repeat,
          repeatType,
        },
      };
      const { promise, resolve } = deferred<number>();
      const onComplete = () => frame.postRender(() => resolve(x.get()));
      await render(
        <template>
          <motion.div
            @animate={{animate}}
            @transition={{transition}}
            @onAnimationComplete={{onComplete}}
            @style={{hash x=x}}
          />
        </template>,
      );
      assert.strictEqual(await promise, expected);
    });
  }

  test('animates previously unseen properties, instant animation', async function (assert) {
    const p = trackedObject<any>({ animate: { x: 100 } });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    p.animate = { y: 100 };
    await settled();
    await nextFrame();
    assert.strictEqual(byTestId('el').style.transform, 'translateY(100px)');
  });

  test('animates previously unseen properties', async function (assert) {
    const p = trackedObject<any>({ animate: { x: 100 } });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @transition={{hash duration=0}}
        />
      </template>,
    );
    p.animate = { y: 100 };
    await settled();
    await nextFrame();
    await nextFrame();
    assert.strictEqual(byTestId('el').style.transform, 'translateY(100px)');
  });

  test('converts unseen zero unit types to number', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{hash borderRadius=20}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
          @style={{hash borderRadius="0px"}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(byTestId('el').style.borderRadius, '20px');
  });

  test('animates previously unseen CSS variables', async function (assert) {
    let latestColor = '';
    const { promise, resolve } = deferred();
    const style = { '--foo': '#fff' };
    const animate = { '--foo': '#000' };
    const onUpdate = (latest: Record<string, string>) =>
      (latestColor = latest['--foo']!);
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @style={{style}}
          @animate={{animate}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(latestColor, '#000');
  });

  test("doesn't render unseen values before their origin is read", async function (assert) {
    const original = CSSStyleDeclaration.prototype.setProperty;
    const written: unknown[] = [];
    CSSStyleDeclaration.prototype.setProperty = function (
      this: CSSStyleDeclaration,
      name: string,
      value: string | null,
      priority?: string,
    ) {
      if (name === '--foo') written.push(value);
      return original.call(this, name, value, priority);
    };
    try {
      const animate = { '--foo': 100 };
      await render(
        <template>
          <motion.div
            data-testid="el"
            @initial={{hash opacity=0.5}}
            @animate={{animate}}
            @transition={{hash delay=1}}
          />
        </template>,
      );
      const { opacity } = byTestId('el').style;
      await nextFrame();
      assert.strictEqual(opacity, '0.5');
      assert.notOk(written.includes(undefined));
    } finally {
      CSSStyleDeclaration.prototype.setProperty = original;
    }
  });

  test('animates a removed transform back to its default when initial is set', async function (assert) {
    for (const initial of [{ opacity: 0 }, 'hidden']) {
      const p = trackedObject<any>({
        show: true,
        animate: { opacity: 1, x: 100 },
      });
      const variants = { hidden: { opacity: 0 } };
      await render(
        <template>
          {{#if p.show}}
            <motion.div
              data-testid="el"
              @initial={{initial}}
              @animate={{p.animate}}
              @variants={{variants}}
              @transition={{hash duration=0}}
            />
          {{/if}}
        </template>,
      );
      await wait(50);
      p.animate = { opacity: 1 };
      await settled();
      await wait(50);
      await nextFrame();
      assert.strictEqual(
        byTestId('el').style.transform,
        'none',
        `initial: ${JSON.stringify(initial)}`,
      );
    }
  });

  test("renders an independent transform's base, and nothing before its origin is read", async function (assert) {
    // In Ember the first render is written in the same afterRender flush
    // that mounts the element, so only the after-mount value is checked.
    await render(
      <template>
        <motion.div
          data-testid="a"
          @transition={{hash delay=1}}
          @animate={{hash x=100}}
        />
      </template>,
    );
    // The origin can be read from the computed transform, so don't
    // overwrite it first
    assert.strictEqual(byTestId('a').style.transform, '');

    await render(
      <template>
        <motion.div
          data-testid="b"
          @transition={{hash delay=1}}
          @animate={{hash x=100}}
          @style={{hash x=20}}
        />
      </template>,
    );
    assert.strictEqual(byTestId('b').style.transform, 'translateX(20px)');

    await render(
      <template>
        <motion.div
          data-testid="c"
          @transition={{hash delay=1}}
          @animate={{hash x=100}}
          @initial={{hash x=10}}
        />
      </template>,
    );
    assert.strictEqual(byTestId('c').style.transform, 'translateX(10px)');
  });

  test('forces an animation to fallback if has been set to `null`', async function (assert) {
    const { promise, resolve } = deferred<boolean>();
    const complete = () => resolve(true);
    const p = trackedObject<any>({
      animate: { x: 100 },
      onComplete: undefined,
    });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @onAnimationComplete={{p.onComplete}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    p.animate = { x: null };
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(byTestId('el')), 'none');
    p.animate = { x: 100 };
    p.onComplete = complete;
    await settled();
    assert.true(await promise);
  });

  test("mount animation doesn't run if `initial={false}`", async function (assert) {
    const onComplete = spy();
    const x = motionValue(0);
    const y = motionValue(0);
    const z = motionValue(0);
    await render(
      <template>
        <motion.div
          @initial={{false}}
          @animate={{hash x=20 y=20 transitionEnd=(hash x=10 z=20)}}
          @transition={{hash type=false}}
          @style={{hash x=x y=y z=z}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await wait(10);
    assert.strictEqual(onComplete.calls.length, 0);
    assert.deepEqual([x.get(), y.get(), z.get()], [10, 20, 20]);
  });

  test('unmount cancels active animations', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const onComplete = spy();
    const p = trackedObject({ isVisible: true });
    await render(
      <template>
        {{#if p.isVisible}}
          <motion.div
            @animate={{hash x=20}}
            @transition={{hash duration=0.2}}
            @onAnimationComplete={{onComplete}}
          />
        {{/if}}
      </template>,
    );
    await stepFrames(100);
    p.isVisible = false;
    await settled();
    await stepFrames(200);
    assert.strictEqual(onComplete.calls.length, 0);
  });

  test('animate prop accepts pathOffset', async function (assert) {
    await render(
      <template>
        <motion.div @animate={{hash pathOffset=1 pathSpacing=1}} />
      </template>,
    );
    assert.ok(true);
  });

  const colorCases = [
    ['RGB', 'HSLA', 'rgb(0, 153, 255)', 'hsl(345, 100%, 60%)'],
    ['HEX', 'HSLA', '#0088ff', 'hsl(345, 100%, 60%)'],
    ['HSLA', 'Hex', 'hsla(345, 100%, 60%, 1)', '#0088ff'],
    ['HSLA', 'RGB', 'hsla(345, 100%, 60%, 1)', 'rgba(0, 136, 255, 1)'],
  ] as const;
  for (const [fromName, toName, from, to] of colorCases) {
    test(`Correctly animates from ${fromName} to ${toName}`, async function (assert) {
      const { promise, resolve } = deferred();
      const onComplete = () => resolve(undefined);
      await render(
        <template>
          <motion.div
            data-testid="el"
            @initial={{hash backgroundColor=from}}
            @animate={{hash backgroundColor=to}}
            @onAnimationComplete={{onComplete}}
            @transition={{hash duration=0.01}}
          />
        </template>,
      );
      await promise;
      assert.strictEqual(
        getComputedStyle(byTestId('el')).backgroundColor,
        cssColor(to),
      );
    });
  }

  test('animationStart event fires as expected', async function (assert) {
    const x = motionValue(0);
    const fn = spy();
    x.on('animationStart', fn);
    const { promise, resolve } = deferred();
    const onUpdate = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate={{hash x=100}}
          @transition={{hash duration=0.01}}
          @style={{hash x=x}}
          @onUpdate={{onUpdate}}
        />
      </template>,
    );
    await promise;
    assert.ok(fn.calls.length > 0);
  });

  test("doesn't error when provided unknown animation type", async function (assert) {
    await render(
      <template>
        <motion.div @animate={{hash x=100}} @transition={{hash type="test"}} />
      </template>,
    );
    await nextFrame();
    assert.ok(true);
  });

  test('correctly implements custom mix function', async function (assert) {
    const config = MotionGlobalConfig as { mix?: unknown };
    config.mix = () => () => 'black';
    try {
      const { promise, resolve } = deferred<string>();
      const onUpdate = ({ backgroundColor }: { backgroundColor: string }) =>
        resolve(backgroundColor);
      await render(
        <template>
          <motion.div
            @initial={{hash backgroundColor="rgba(255, 255, 0, 1)"}}
            @animate={{hash backgroundColor="color(display-p3 0 1 0 / 0.5)"}}
            @transition={{hash duration=0.1}}
            @onUpdate={{onUpdate}}
          />
        </template>,
      );
      assert.strictEqual(await promise, 'black');
    } finally {
      delete config.mix;
    }
  });

  test('Correctly animates complex value types on first rerender', async function (assert) {
    const output: string[] = [];
    const { promise, resolve } = deferred();
    const onUpdate = ({ background }: { background: string }) =>
      output.push(background);
    const onComplete = () => resolve(undefined);
    const animate = {
      background:
        'linear-gradient(0deg, hsl(216, 100%, 50%) 0%, hsl(301, 100%, 50%) 100%)',
    };
    const style = {
      background:
        'linear-gradient(180deg, hsl(216, 100%, 50%) 0%, hsl(301, 100%, 50%) 100%)',
    };
    await render(
      <template>
        <motion.div
          @animate={{animate}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
          @style={{style}}
        />
      </template>,
    );
    await promise;
    assert.notStrictEqual(output.length, 1);
  });

  test("Doesn't double-add listeners to externally-provided motion values", async function (assert) {
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const onStart = () => resolve(countChangeSubscribers(x));
    await render(
      <template>
        <motion.div
          @animate={{hash x=100}}
          @transition={{hash duration=0.01}}
          @onAnimationStart={{onStart}}
          @style={{hash x=x}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 1);
  });

  test('Positional values without specific handlers are not measured', async function (assert) {
    const { promise, resolve } = deferred<boolean>();
    const onComplete = () => resolve(true);
    await render(
      <template>
        <motion.div
          @initial={{hash rotate="10deg" x=100}}
          @animate={{hash rotate="2turn" x=200}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    assert.true(await promise);
  });
});

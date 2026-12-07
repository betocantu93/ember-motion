/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/transition-keyframes.test.tsx (MIT).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '../../../helpers/tracked-object.ts';
import { motion, MotionGlobalConfig, motionValue } from 'ember-motion';
import { checkVariantsDidChange } from 'motion-dom';
import {
  byTestId,
  deferred,
  setupManualTiming,
  stepFrames,
  wait,
} from './-utils.ts';

module('ported(react) | motion | keyframes transition', function (hooks) {
  setupRenderingTest(hooks);
  setupManualTiming(hooks);

  test('keyframes as target', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => requestAnimationFrame(() => resolve(undefined));
    const animate = { x: [10, 200] };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash x=0}}
          @animate={{animate}}
          @transition={{hash duration=0.1}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(byTestId('el').style.transform, 'translateX(200px)');
  });

  test('hasUpdated detects only changed keyframe arrays', function (assert) {
    assert.true(checkVariantsDidChange('1', '2'));
    assert.false(checkVariantsDidChange(['1', '2', '3'], ['1', '2', '3']));
    assert.true(checkVariantsDidChange(['1', '2', '3'], ['1', '2', '4']));
  });

  test('keyframes with non-pixel values', async function (assert) {
    const { promise, resolve } = deferred();
    const onComplete = () => requestAnimationFrame(() => resolve(undefined));
    const animate = { width: ['0%', '100%'] };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash width="0%"}}
          @animate={{animate}}
          @transition={{hash duration=0.1}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(byTestId('el').style.width, '100%');
  });

  test('if initial={false}, take state of final keyframe', async function (assert) {
    const x = motionValue(0);
    const variants = { a: { x: [0, 100] }, b: { x: [0, 100] } };
    const transition = { ease: () => 0.5, duration: 10 };
    await render(
      <template>
        <motion.div
          @initial={{false}}
          @animate="a"
          @variants={{variants}}
          @transition={{transition}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await wait(50);
    assert.strictEqual(x.get(), 100);
  });

  test('keyframes animation reruns when variants change and keyframes are the same', async function (assert) {
    const x = motionValue(0);
    const p = trackedObject({ animate: 'a' });
    const variants = {
      a: { x: [0, 100] },
      b: { x: [0, 100], transition: { type: false } },
    };
    const transition = { ease: () => 0.5, duration: 10 };
    await render(
      <template>
        <motion.div
          @initial={{false}}
          @animate={{p.animate}}
          @variants={{variants}}
          @transition={{transition}}
          @style={{hash x=x}}
        />
      </template>,
    );
    p.animate = 'b';
    await settled();
    p.animate = 'a';
    await settled();
    await wait(50);
    assert.strictEqual(x.get(), 50);
  });

  test('issue #2855: keyframes with shared values across variants rerun on each change', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const z = motionValue(0);
    const updateCounts: number[] = [];
    const p = trackedObject({ animate: 'start' });
    const variants = {
      start: { rotateZ: [0, 10, 0] },
      end: { rotateZ: [0, 10, 0] },
    };
    const recordAndReset = async () => {
      let count = 0;
      const unsubscribe = z.on('change', () => count++);
      await stepFrames(100);
      unsubscribe();
      updateCounts.push(count);
    };
    await render(
      <template>
        <motion.div
          @animate={{p.animate}}
          @variants={{variants}}
          @transition={{hash duration=0.05 ease="linear"}}
          @style={{hash rotateZ=z}}
        />
      </template>,
    );
    await recordAndReset();
    p.animate = 'end';
    await settled();
    await recordAndReset();
    p.animate = 'start';
    await settled();
    await recordAndReset();

    assert.ok(updateCounts[0]! > 0);
    assert.ok(updateCounts[1]! > 0);
    assert.ok(updateCounts[2]! > 0);
  });

  test('times works as expected', async function (assert) {
    const output: number[] = [];
    const { promise, resolve } = deferred();
    const animate = { x: [50, 100, 200, 300] };
    const transition = { duration: 0.1, times: [0, 0, 1, 1] };
    const onUpdate = (latest: { x: number }) =>
      output.push(Math.round(latest.x));
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate={{animate}}
          @transition={{transition}}
          @onUpdate={{onUpdate}}
          @onAnimationComplete={{onComplete}}
          @style={{hash willChange="auto"}}
        />
      </template>,
    );
    await promise;
    assert.ok(output[0]! >= 100, String(output));
    assert.ok(output[output.length - 2]! <= 200, String(output));
  });
});

/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/animated-values.test.tsx (MIT).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import {
  motion,
  motionValue,
  useMotionTemplate,
  useMotionValue,
  useTransform,
} from 'ember-motion';
import { byTestId, deferred, nextFrame } from './-utils.ts';

const degreesToRadians = (degrees: number) => (degrees * Math.PI) / 180;

module('ported(react) | motion | values prop', function (hooks) {
  setupRenderingTest(hooks);

  test('Performs animations only on motion values provided via values', async function (assert) {
    const x = motionValue(0);
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @values={{hash x=x}}
          @animate={{hash x=20}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(x.get(), 20);
    assert.notStrictEqual(byTestId('el').style.transform, 'translateX(20px)');
  });

  test('Still correctly renders values provided via style', async function (assert) {
    const x = motionValue(0);
    const doubleX = useTransform(x, [0, 1], [0, 2], { clamp: false });
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @values={{hash x=x}}
          @animate={{hash x=20}}
          @style={{hash x=doubleX}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    await nextFrame();
    assert.strictEqual(x.get(), 20);
    assert.strictEqual(byTestId('el').style.transform, 'translateX(40px)');
  });

  test("Doesn't render custom values", async function (assert) {
    const distance = useMotionValue(100);
    const angle = useMotionValue(45);
    const x = useTransform([distance, angle], (latest: number[]) =>
      Math.floor(Math.sin(degreesToRadians(latest[1]!)) * latest[0]!),
    );
    const y = useTransform([distance, angle], (latest: number[]) =>
      Math.floor(Math.cos(degreesToRadians(latest[1]!)) * latest[0]!),
    );
    const animate = { distance: 50 };
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{animate}}
          @values={{hash distance=distance}}
          @style={{hash x=x y=y}}
          @transition={{hash duration=0.01}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    await nextFrame();
    const element = byTestId('el');
    assert.strictEqual(x.get(), 35);
    assert.strictEqual(
      element.style.transform,
      'translateX(35px) translateY(35px)',
    );
    assert.notOk(element.getAttribute('style')?.includes('distance'));
  });

  test('Prioritises transform over independent transforms', async function (assert) {
    const x = useMotionValue(100);
    const scale = useMotionValue(2);
    const transform = useMotionTemplate`scale(${scale}) translateX(${x}px)`;
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{hash x=50}}
          @transition={{hash duration=0.01}}
          @values={{hash x=x scale=scale}}
          @style={{hash transform=transform scale=scale}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    await nextFrame();
    assert.strictEqual(x.get(), 50);
    assert.strictEqual(
      byTestId('el').style.transform,
      'scale(2) translateX(50px)',
    );
  });

  test('Is defensive against undefined motion values', async function (assert) {
    const values = { x: undefined };
    await render(
      <template>
        <motion.div
          @animate={{hash x=1}}
          @initial={{hash x=0}}
          @values={{values}}
        />
      </template>,
    );
    assert.ok(true);
  });
});

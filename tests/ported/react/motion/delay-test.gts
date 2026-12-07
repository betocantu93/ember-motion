/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/delay.test.tsx (MIT).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { motion, motionValue, stagger } from 'ember-motion';
import type { Variants } from 'motion-dom';

const nextAnimationFrame = () => new Promise((r) => requestAnimationFrame(r));

module('ported(react) | motion | delay attr', function (hooks) {
  setupRenderingTest(hooks);

  test('in transition prop', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <motion.div
          @animate={{hash x=10}}
          @transition={{hash delay=1 type=false}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('value-specific delay on instant transition', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <motion.div
          @animate={{hash x=10}}
          @transition={{hash x=(hash delay=1 type=false)}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('value-specific delay on animation', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <motion.div
          @animate={{hash x=10}}
          @transition={{hash x=(hash delay=1)}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('in animate.transition', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <motion.div
          @animate={{hash x=10 transition=(hash delay=1 type=false)}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('in variant', async function (assert) {
    const x = motionValue(0);
    const variants = {
      visible: { x: 10, transition: { delay: 1, type: false } },
    };
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @animate="visible"
          @style={{hash x=x}}
        />
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('in variant children via delayChildren', async function (assert) {
    const x = motionValue(0);
    const parent: Variants = {
      visible: {
        x: 10,
        transition: { delay: 0, delayChildren: 1, type: false },
      },
    };
    const child: Variants = { visible: { x: 10, transition: { type: false } } };
    await render(
      <template>
        <motion.div @variants={{parent}} @animate="visible">
          <motion.div @variants={{child}} @style={{hash x=x}} />
        </motion.div>
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('in variant children via staggerChildren', async function (assert) {
    const x = motionValue(0);
    const parent: Variants = {
      visible: {
        x: 10,
        transition: { delay: 0, staggerChildren: 1, type: false },
      },
    };
    const child: Variants = { visible: { x: 10, transition: { type: false } } };
    await render(
      <template>
        <motion.div @variants={{parent}} @animate="visible">
          <motion.div @variants={{child}} />
          <motion.div @variants={{child}} @style={{hash x=x}} />
        </motion.div>
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });

  test('in variant children via delayChildren: stagger(interval)', async function (assert) {
    const x = motionValue(0);
    const parent: Variants = {
      visible: {
        x: 10,
        transition: { delay: 0, delayChildren: stagger(1), type: false },
      },
    };
    const child: Variants = { visible: { x: 10, transition: { type: false } } };
    await render(
      <template>
        <motion.div @variants={{parent}} @animate="visible">
          <motion.div @variants={{child}} />
          <motion.div @variants={{child}} @style={{hash x=x}} />
        </motion.div>
      </template>,
    );
    await nextAnimationFrame();
    assert.strictEqual(x.get(), 0);
  });
});

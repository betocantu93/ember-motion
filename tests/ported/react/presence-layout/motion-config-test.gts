/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/components/MotionConfig/__tests__/MotionConfig.test.tsx
 * packages/framer-motion/src/components/MotionConfig/__tests__/index.test.tsx
 *
 * React's tests read MotionConfigContext with a consumer component. Ember
 * has no context to read, so the consumer is a motion element without its
 * own transition: the config it picked up is its VisualElement's
 * `props.transition`.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { motionValue, type Transition } from 'motion';
import { visualElementStore } from 'motion-dom';
import { motion, MotionConfig } from 'ember-motion';
import { nextFrame } from './-utils.ts';

const transitionOf = (id: string) =>
  (
    visualElementStore.get(document.getElementById(id)!)!.getProps() as {
      transition?: Transition;
    }
  ).transition as Record<string, unknown>;

module('ported | react | MotionConfig', function (hooks) {
  setupRenderingTest(hooks);

  test('Passes down transition', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring"}}><motion.div
            id="consumer"
          /></MotionConfig>
      </template>,
    );
    assert.strictEqual(transitionOf('consumer').type, 'spring');
  });

  test('Passes down transition changes', async function (assert) {
    class S {
      @tracked type: 'spring' | 'tween' = 'spring';
    }
    const s = new S();
    await render(
      <template>
        <MotionConfig @transition={{hash type=s.type}}><motion.div
            id="consumer"
            @animate={{hash opacity=1}}
          /></MotionConfig>
      </template>,
    );
    s.type = 'tween';
    await settled();
    assert.strictEqual(transitionOf('consumer').type, 'tween');
  });

  test('Nested MotionConfig without inherit fully replaces parent transition', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring" duration=1}}>
          <MotionConfig @transition={{hash delay=0.5}}><motion.div
              id="consumer"
            /></MotionConfig>
        </MotionConfig>
      </template>,
    );
    const transition = transitionOf('consumer');
    assert.strictEqual(transition.delay, 0.5);
    assert.strictEqual(transition.type, undefined);
    assert.strictEqual(transition.duration, undefined);
  });

  test('Nested MotionConfig with inherit shallow-merges with parent transition', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring" duration=1}}>
          <MotionConfig @transition={{hash inherit=true delay=0.5}}><motion.div
              id="consumer"
            /></MotionConfig>
        </MotionConfig>
      </template>,
    );
    const transition = transitionOf('consumer');
    assert.strictEqual(transition.type, 'spring');
    assert.strictEqual(transition.duration, 1);
    assert.strictEqual(transition.delay, 0.5);
  });

  test('inherit key is stripped from resulting transition', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring"}}>
          <MotionConfig @transition={{hash inherit=true delay=0.5}}><motion.div
              id="consumer"
            /></MotionConfig>
        </MotionConfig>
      </template>,
    );
    assert.false('inherit' in transitionOf('consumer'));
  });

  test('inherit inner keys win over parent keys', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring" duration=1}}>
          <MotionConfig
            @transition={{hash inherit=true duration=2 delay=0.5}}
          ><motion.div id="consumer" /></MotionConfig>
        </MotionConfig>
      </template>,
    );
    const transition = transitionOf('consumer');
    assert.strictEqual(transition.type, 'spring');
    assert.strictEqual(transition.duration, 2);
    assert.strictEqual(transition.delay, 0.5);
  });

  test('inherit cascades through deeply nested MotionConfigs', async function (assert) {
    await render(
      <template>
        <MotionConfig @transition={{hash type="spring" duration=1}}>
          <MotionConfig @transition={{hash inherit=true delay=0.5}}>
            <MotionConfig
              @transition={{hash inherit=true ease="easeIn"}}
            ><motion.div id="consumer" /></MotionConfig>
          </MotionConfig>
        </MotionConfig>
      </template>,
    );
    const transition = transitionOf('consumer');
    assert.strictEqual(transition.type, 'spring');
    assert.strictEqual(transition.duration, 1);
    assert.strictEqual(transition.delay, 0.5);
    assert.strictEqual(transition.ease, 'easeIn');
  });

  test("a nested MotionConfig keeps the parent values it doesn't set", async function (assert) {
    // Ember-specific: an inner <MotionConfig> that doesn't pass
    // @skipAnimations mustn't override the outer one with undefined.
    const x = motionValue(0);
    await render(
      <template>
        <MotionConfig @skipAnimations={{true}}>
          <MotionConfig @transition={{hash duration=2}}>
            <motion.div @animate={{hash x=100}} @style={{hash x=x}} />
          </MotionConfig>
        </MotionConfig>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(x.get(), 100);
  });
});

module(
  'ported | react | MotionConfig reducedMotion and skipAnimations',
  function (hooks) {
    setupRenderingTest(hooks);

    test('reducedMotion makes transforms animate instantly', async function (assert) {
      const x = motionValue(0);
      const opacity = motionValue(0);
      await render(
        <template>
          <MotionConfig @reducedMotion="always">
            <motion.div
              @animate={{hash opacity=1 x=100}}
              @transition={{hash duration=2}}
              @style={{hash x=x opacity=opacity}}
            />
          </MotionConfig>
        </template>,
      );
      await nextFrame();
      assert.strictEqual(x.get(), 100);
      assert.notStrictEqual(opacity.get(), 1);
    });

    test('skipAnimations makes all animations complete instantly', async function (assert) {
      const x = motionValue(0);
      const opacity = motionValue(0);
      await render(
        <template>
          <MotionConfig @skipAnimations={{true}}>
            <motion.div
              @animate={{hash opacity=1 x=100}}
              @transition={{hash duration=2}}
              @style={{hash x=x opacity=opacity}}
            />
          </MotionConfig>
        </template>,
      );
      await nextFrame();
      assert.strictEqual(x.get(), 100);
      assert.strictEqual(opacity.get(), 1);
    });

    test('skipAnimations=false does not skip animations', async function (assert) {
      const x = motionValue(0);
      const opacity = motionValue(0);
      await render(
        <template>
          <MotionConfig @skipAnimations={{false}}>
            <motion.div
              @animate={{hash opacity=1 x=100}}
              @transition={{hash duration=2}}
              @style={{hash x=x opacity=opacity}}
            />
          </MotionConfig>
        </template>,
      );
      await nextFrame();
      assert.notStrictEqual(x.get(), 100);
      assert.notStrictEqual(opacity.get(), 1);
    });

    test('skipAnimations is scoped to component tree', async function (assert) {
      const x1 = motionValue(0);
      const opacity1 = motionValue(0);
      const x2 = motionValue(0);
      const opacity2 = motionValue(0);
      await render(
        <template>
          <MotionConfig @skipAnimations={{true}}>
            <motion.div
              @animate={{hash opacity=1 x=100}}
              @transition={{hash duration=2}}
              @style={{hash x=x1 opacity=opacity1}}
            />
          </MotionConfig>
          <motion.div
            @animate={{hash opacity=1 x=100}}
            @transition={{hash duration=2}}
            @style={{hash x=x2 opacity=opacity2}}
          />
        </template>,
      );
      await nextFrame();
      assert.strictEqual(x1.get(), 100);
      assert.strictEqual(opacity1.get(), 1);
      assert.notStrictEqual(x2.get(), 100);
      assert.notStrictEqual(opacity2.get(), 1);
    });
  },
);

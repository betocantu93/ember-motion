/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/transition-out.test.tsx (MIT).
 *
 * `transition.out` (#1725): the transition a value uses when it leaves a
 * state for a lower-priority one. Instant (`type: false`) transitions are
 * compared against `delay: 10`/`duration: 10` ones, so a frame or two tells
 * them apart.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { array, hash } from '@ember/helper';
import { trackedObject } from '../../../helpers/tracked-object.ts';
import { AnimatePresence, motion, motionValue } from 'ember-motion';
import type { Variants } from 'motion-dom';
import {
  byTestId,
  frames,
  pointerDown,
  pointerEnter,
  pointerLeave,
  pointerUp,
} from './-utils.ts';

module('ported(react) | motion | transition.out', function (hooks) {
  setupRenderingTest(hooks);

  test("initial's out transition is used for the mount animation only", async function (assert) {
    const opacity = motionValue(0);
    const p = trackedObject({ target: 1 });
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=0 transition=(hash out=(hash type=false))}}
          @animate={{hash opacity=p.target}}
          @transition={{hash delay=10}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await frames();
    // initial -> animate uses initial's out transition, no delay
    assert.strictEqual(opacity.get(), 1);

    // Later changes to animate use the normal transition again
    p.target = 0.5;
    await settled();
    await frames();
    assert.strictEqual(opacity.get(), 1);
  });

  test("initial's out transition from a variant label", async function (assert) {
    const opacity = motionValue(0);
    const variants = {
      hidden: { opacity: 0, transition: { out: { type: false } } },
      visible: { opacity: 1, transition: { delay: 10 } },
    };
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial="hidden"
          @animate="visible"
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await frames();
    assert.strictEqual(opacity.get(), 1);
  });

  test("variant children use the inherited initial's out transition on mount", async function (assert) {
    const parentOpacity = motionValue(0);
    const childOpacity = motionValue(0);
    const variants: Variants = {
      hidden: { opacity: 0, transition: { out: { type: false } } },
      visible: { opacity: 1, transition: { delay: 10 } },
    };
    await render(
      <template>
        <motion.div
          @initial="hidden"
          @animate="visible"
          @variants={{variants}}
          @style={{hash opacity=parentOpacity}}
        >
          <motion.div
            @variants={{variants}}
            @style={{hash opacity=childOpacity}}
          />
        </motion.div>
      </template>,
    );
    await frames();
    assert.deepEqual([parentOpacity.get(), childOpacity.get()], [1, 1]);
  });

  test("initial's out transition doesn't apply to values initial doesn't change on mount", async function (assert) {
    const x = motionValue(0);
    const p = trackedObject({ target: 0 });
    await render(
      <template>
        <motion.div
          @initial={{hash x=0 transition=(hash out=(hash type=false))}}
          @animate={{hash x=p.target}}
          @transition={{hash delay=10}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await frames();
    p.target = 10;
    await settled();
    await frames();
    assert.strictEqual(x.get(), 0);
  });

  test("the issue's example: delay applies to the mount animation, not hover end", async function (assert) {
    const scale = motionValue(0);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash scale=0 transition=(hash out=(hash delay=10))}}
          @animate={{hash scale=1 transition=(hash type=false)}}
          @whileHover={{hash scale=2 transition=(hash type=false)}}
          @style={{hash scale=scale}}
        />
      </template>,
    );
    await frames();
    assert.strictEqual(scale.get(), 0);

    // Hovering interrupts the delayed mount animation
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(scale.get(), 2);

    // Returning to animate uses animate's own transition, no delay
    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(scale.get(), 1);
  });

  test("out: true reuses whileHover's transition when hover ends", async function (assert) {
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash opacity=0.5 transition=(hash delay=10)}}
          @whileHover={{hash opacity=1 transition=(hash type=false out=true)}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 0.5);
  });

  test('without out, the state being entered defines the transition (unchanged)', async function (assert) {
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash opacity=0.5 transition=(hash delay=10)}}
          @whileHover={{hash opacity=1 transition=(hash type=false)}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);
  });

  test('out can be a separate transition for leaving', async function (assert) {
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash opacity=0.5}}
          @transition={{hash delay=10}}
          @whileHover={{hash
            opacity=1
            transition=(hash type=false out=(hash type=false))
          }}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 0.5);
  });

  test('applies when no lower state defines the value', async function (assert) {
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @transition={{hash delay=10}}
          @whileHover={{hash opacity=1 transition=(hash type=false out=true)}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 0.5);
  });

  test('value-specific transitions inside an out transition', async function (assert) {
    const opacity = motionValue(0.5);
    const x = motionValue(0);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash opacity=0.5 x=0}}
          @transition={{hash delay=10}}
          @whileHover={{hash
            opacity=1
            x=10
            transition=(hash
              type=false out=(hash delay=10 opacity=(hash type=false))
            )
          }}
          @style={{hash opacity=opacity x=x}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.deepEqual([opacity.get(), x.get()], [1, 10]);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.deepEqual([opacity.get(), x.get()], [0.5, 10]);
  });

  test('a higher-priority state entering uses its own transition', async function (assert) {
    const scale = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash scale=1}}
          @whileHover={{hash scale=1.5 transition=(hash type=false out=true)}}
          @whileTap={{hash scale=0.5 transition=(hash delay=10)}}
          @style={{hash scale=scale}}
        />
      </template>,
    );
    const el = byTestId('el');
    await pointerEnter(el);
    await frames();
    assert.strictEqual(scale.get(), 1.5);

    // Hover is overridden, not left: whileTap's delay applies
    await pointerDown(el);
    await frames();
    assert.strictEqual(scale.get(), 1.5);

    // Tap ends: entering whileHover again uses its transition
    await pointerUp(el);
    await frames();
    assert.strictEqual(scale.get(), 1.5);

    // Hover ends: its out transition is used
    await pointerLeave(el);
    await frames();
    assert.strictEqual(scale.get(), 1);
  });

  test('whileTap out applies when returning to whileHover', async function (assert) {
    const scale = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash scale=1}}
          @transition={{hash delay=10}}
          @whileHover={{hash scale=1.5}}
          @whileTap={{hash scale=0.5 transition=(hash type=false out=true)}}
          @style={{hash scale=scale}}
        />
      </template>,
    );
    const el = byTestId('el');
    await pointerEnter(el);
    await pointerDown(el);
    await frames();
    assert.strictEqual(scale.get(), 0.5);

    await pointerUp(el);
    await frames();
    assert.strictEqual(scale.get(), 1.5);
  });

  test('works with variants, including variant children', async function (assert) {
    const parentOpacity = motionValue(0.5);
    const childOpacity = motionValue(0.5);
    const variants: Variants = {
      rest: { opacity: 0.5, transition: { delay: 10 } },
      hover: { opacity: 1, transition: { type: false, out: true } },
    };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate="rest"
          @whileHover="hover"
          @variants={{variants}}
          @style={{hash opacity=parentOpacity}}
        >
          <motion.div
            @variants={{variants}}
            @style={{hash opacity=childOpacity}}
          />
        </motion.div>
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.deepEqual([parentOpacity.get(), childOpacity.get()], [1, 1]);

    await pointerLeave(byTestId('el'));
    await frames();
    assert.deepEqual([parentOpacity.get(), childOpacity.get()], [0.5, 0.5]);
  });

  test("is used once: the next change into animate uses animate's transition", async function (assert) {
    const opacity = motionValue(0.5);
    const p = trackedObject({ target: 0.5 });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash opacity=p.target transition=(hash delay=10)}}
          @whileHover={{hash opacity=1 transition=(hash type=false out=true)}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    await pointerLeave(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 0.5);

    p.target = 0;
    await settled();
    await frames();
    assert.strictEqual(opacity.get(), 0.5);
  });

  test("setting only out keeps the value's default transition into the state", async function (assert) {
    const x = motionValue(0);
    const values: number[] = [];
    x.on('change', (v) => values.push(v));
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate={{hash x=0}}
          @whileHover={{hash x=100 transition=(hash out=(hash type=false))}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames(40);
    // x's default transition is an underdamped spring, which overshoots
    assert.ok(Math.max(...values) > 100);
  });

  test('with a list of labels, the last label that sets out applies to all its values', async function (assert) {
    const opacity = motionValue(0.5);
    const x = motionValue(0);
    const variants = {
      rest: { opacity: 0.5, x: 0, transition: { delay: 10 } },
      fade: { opacity: 1, transition: { type: false, out: true } },
      move: { x: 10, transition: { type: false } },
    };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{false}}
          @animate="rest"
          @whileHover={{array "fade" "move"}}
          @variants={{variants}}
          @style={{hash opacity=opacity x=x}}
        />
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.deepEqual([opacity.get(), x.get()], [1, 10]);

    // out is tracked per state, not per value, so x (from "move", which has
    // no out) also leaves with "fade"'s out transition.
    await pointerLeave(byTestId('el'));
    await frames();
    assert.deepEqual([opacity.get(), x.get()], [0.5, 0]);
  });

  test("exiting while hovered uses exit's transition, not hover's out", async function (assert) {
    const opacity = motionValue(0.5);
    const p = trackedObject({ isVisible: true });
    await render(
      <template>
        <AnimatePresence>
          {{#if p.isVisible}}
            <motion.div
              data-testid="el"
              @initial={{false}}
              @animate={{hash opacity=0.5}}
              @whileHover={{hash
                opacity=1
                transition=(hash type=false out=true)
              }}
              @exit={{hash opacity=0 transition=(hash delay=10)}}
              @style={{hash opacity=opacity}}
            />
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await pointerEnter(byTestId('el'));
    await frames();
    assert.strictEqual(opacity.get(), 1);

    p.isVisible = false;
    await settled();
    await frames();
    assert.strictEqual(opacity.get(), 1);
  });
});

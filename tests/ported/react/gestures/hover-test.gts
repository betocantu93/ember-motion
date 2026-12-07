/**
 * Ported from framer-motion src/gestures/__tests__/hover.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { frame, motion, motionValue } from 'ember-motion';
import { isDragging } from 'motion-dom';
import {
  nextFrame,
  pointerDown,
  pointerEnter,
  pointerLeave,
  pointerUp,
  spy,
} from './-utils.ts';

const el = () => document.querySelector('[data-testid="el"]') as HTMLElement;

module('react | gestures | hover', function (hooks) {
  setupRenderingTest(hooks);

  test('hover event listeners fire', async function (assert) {
    const hoverIn = spy();
    const hoverOut = spy();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @onHoverStart={{hoverIn}}
          @onHoverEnd={{hoverOut}}
        />
      </template>,
    );
    pointerEnter(el());
    pointerLeave(el());
    await nextFrame();
    assert.strictEqual(hoverIn.callCount, 1);
    assert.strictEqual(hoverOut.callCount, 1);
  });

  test('filters touch events', async function (assert) {
    const hoverIn = spy();
    const hoverOut = spy();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @onHoverStart={{hoverIn}}
          @onHoverEnd={{hoverOut}}
        />
      </template>,
    );
    pointerEnter(el(), { pointerType: 'touch' });
    pointerLeave(el(), { pointerType: 'touch' });
    await nextFrame();
    assert.strictEqual(hoverIn.callCount, 0);
    assert.strictEqual(hoverOut.callCount, 0);
  });

  test('whileHover applied', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover={{hash opacity=0}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    pointerEnter(el());
    await nextFrame();
    assert.strictEqual(opacity.get(), 0);
  });

  test('whileHover applied as variant', async function (assert) {
    const target = 0.5;
    const variants = { hidden: { opacity: target } };
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover="hidden"
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    pointerEnter(el());
    await nextFrame();
    assert.strictEqual(opacity.get(), target);
  });

  test('whileHover propagates to children', async function (assert) {
    const target = 0.2;
    const parent = { hidden: { opacity: 0.8 } };
    const child = { hidden: { opacity: target } };
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover="hidden"
          @variants={{parent}}
          @transition={{hash type=false}}
        >
          <motion.div
            @variants={{child}}
            @style={{hash opacity=opacity}}
            @transition={{hash type=false}}
          />
        </motion.div>
      </template>,
    );
    pointerEnter(el());
    await nextFrame();
    assert.strictEqual(opacity.get(), target);
  });

  test('whileHover is unapplied when hover ends', async function (assert) {
    const variants = {
      hidden: { opacity: 0.5, transitionEnd: { opacity: 0.75 } },
    };
    const opacity = motionValue(1);
    const done = new Promise((resolve) => {
      let hasMousedOut = false;
      const onComplete = () => {
        frame.postRender(() => hasMousedOut && resolve(opacity.get()));
      };
      void render(
        <template>
          <motion.div
            data-testid="el"
            @whileHover="hidden"
            @variants={{variants}}
            @transition={{hash type=false}}
            @style={{hash opacity=opacity}}
            @onAnimationComplete={{onComplete}}
          />
        </template>,
      ).then(async () => {
        pointerEnter(el());
        await nextFrame();
        setTimeout(() => {
          hasMousedOut = true;
          pointerLeave(el());
        }, 10);
      });
    });
    assert.strictEqual(await done, 1);
  });

  test('Correctly uses transition applied to initial', async function (assert) {
    const variants = {
      initial: { opacity: 0.9, transition: { type: false } },
      hidden: {
        opacity: 0.5,
        transition: { type: false },
        transitionEnd: { opacity: 0.75 },
      },
    };
    const opacity = motionValue(0.9);
    const done = new Promise((resolve) => {
      let hasMousedOut = false;
      const onComplete = () => {
        frame.postRender(() => hasMousedOut && resolve(opacity.get()));
      };
      void render(
        <template>
          <motion.div
            data-testid="el"
            @whileHover="hidden"
            @variants={{variants}}
            @style={{hash opacity=opacity}}
            @onAnimationComplete={{onComplete}}
          />
        </template>,
      ).then(async () => {
        pointerEnter(el());
        await nextFrame();
        setTimeout(() => {
          hasMousedOut = true;
          pointerLeave(el());
        }, 10);
      });
    });
    assert.strictEqual(await done, 0.9);
  });

  test('whileHover is unapplied after drag ends when pointer left element during drag', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = el();

    pointerEnter(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    // Press and start drag
    pointerDown(element);
    isDragging.x = true;

    // pointerLeave during drag is deferred
    pointerLeave(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    // End drag, then release pointer
    isDragging.x = false;
    pointerUp(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test('whileHover remains active when pointer is over element after drag ends', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = el();

    pointerEnter(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    pointerDown(element);
    isDragging.x = true;

    // End drag without pointerLeave (pointer still over element)
    isDragging.x = false;
    pointerUp(element);

    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);
  });

  test('whileHover stays active during press and deactivates on release outside element', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = el();

    pointerEnter(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    pointerDown(element);
    // Pointer leaves while pressed (no drag involved)
    pointerLeave(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    // Release pointer (outside element)
    pointerUp(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test('whileHover stays active during press when pointer leaves before drag starts', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @drag={{true}}
          @whileHover={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = el();

    pointerEnter(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    // Press down (drag hasn't started yet — needs movement threshold)
    pointerDown(element);
    pointerLeave(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    pointerUp(element);
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test("whileHover only animates values that aren't being controlled by a higher-priority gesture", async function (assert) {
    const variants = {
      hovering: { opacity: 0.5, scale: 0.5 },
      tapping: { scale: 2 },
    };
    const opacity = motionValue(1);
    const scale = motionValue(1);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @whileHover="hovering"
          @whileTap="tapping"
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity scale=scale}}
        />
      </template>,
    );

    await nextFrame();
    pointerDown(el());
    await nextFrame();
    pointerEnter(el());
    await nextFrame();

    assert.deepEqual([opacity.get(), scale.get()], [0.5, 2]);
    pointerUp(el());
  });

  /**
   * A motion component that animated scale from initial to animate can be
   * given a new set of args with only whileHover/whileTap. The removed
   * animate value stays where it is, but that must become its new resting
   * value (#3787).
   */
  test('whileHover returns to rest after initial and animate are removed', async function (assert) {
    class State {
      @tracked second = false;
      get initial() {
        return this.second ? undefined : { scale: 0.5 };
      }
      get animate() {
        return this.second ? undefined : { scale: 1 };
      }
      get whileHover() {
        return this.second ? { scale: 1.2 } : undefined;
      }
    }
    const s = new State();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{s.initial}}
          @animate={{s.animate}}
          @whileHover={{s.whileHover}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    const element = el();
    assert.strictEqual(element.style.transform, 'none');

    s.second = true;
    await settled();
    await nextFrame();
    assert.strictEqual(element.style.transform, 'none');

    pointerEnter(element);
    await nextFrame();
    assert.strictEqual(element.style.transform, 'scale(1.2)');

    pointerLeave(element);
    await nextFrame();
    assert.strictEqual(element.style.transform, 'none');
  });

  test('whileTap returns to rest after initial and animate are removed', async function (assert) {
    class State {
      @tracked second = false;
      get initial() {
        return this.second ? undefined : { scale: 0.5 };
      }
      get animate() {
        return this.second ? undefined : { scale: 1 };
      }
      get whileTap() {
        return this.second ? { scale: 0.8 } : undefined;
      }
    }
    const s = new State();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{s.initial}}
          @animate={{s.animate}}
          @whileTap={{s.whileTap}}
          @transition={{hash type=false}}
        />
      </template>,
    );
    await nextFrame();
    const element = el();

    s.second = true;
    await settled();
    await nextFrame();

    pointerDown(element);
    await nextFrame();
    assert.strictEqual(element.style.transform, 'scale(0.8)');

    pointerUp(element);
    await nextFrame();
    assert.strictEqual(element.style.transform, 'none');
  });
});

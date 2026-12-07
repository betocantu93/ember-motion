/**
 * Ported from framer-motion src/gestures/__tests__/press-options.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { motion, motionValue } from 'ember-motion';
import {
  nextFrame,
  pointerDown,
  pointerUp,
  spy,
  stepFrames,
  withManualFrames,
} from './-utils.ts';

const el = () => document.querySelector('[data-testid="el"]') as HTMLElement;

module('react | gestures | tap prop', function (hooks) {
  setupRenderingTest(hooks);
  withManualFrames(hooks);

  test('count: onTapStart fires on the first press, onTap on the second', async function (assert) {
    const onTapStart = spy();
    const onTap = spy();
    const onTapCancel = spy();
    const opacity = motionValue(0.5);
    const history: number[] = [];
    opacity.on('change', (v) => history.push(v));

    await render(
      <template>
        <motion.div
          data-testid="el"
          @tap={{hash count=2}}
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
          @onTapStart={{onTapStart}}
          @onTap={{onTap}}
          @onTapCancel={{onTapCancel}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    await stepFrames(50);
    assert.strictEqual(onTapStart.callCount, 1);
    assert.strictEqual(opacity.get(), 1);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 0);

    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTapStart.callCount, 1);
    assert.strictEqual(onTap.callCount, 1);
    assert.strictEqual(onTapCancel.callCount, 0);
    // No flicker: whileTap stays on across the sequence
    assert.deepEqual(history, [1, 0.5]);
  });

  test('count: an unfinished sequence fires onTapCancel', async function (assert) {
    const onTap = spy();
    const onTapCancel = spy();
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @tap={{hash count=2}}
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
          @onTap={{onTap}}
          @onTapCancel={{onTapCancel}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(opacity.get(), 1);

    await stepFrames(400);
    assert.strictEqual(onTapCancel.callCount, 1);
    assert.strictEqual(onTap.callCount, 0);
    assert.strictEqual(opacity.get(), 0.5);
  });

  test('hold: whileTap and onTapStart fire on press, onTap after the hold', async function (assert) {
    const onTapStart = spy();
    const onTap = spy();
    const onTapCancel = spy();
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @tap={{hash hold=0.5}}
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
          @onTapStart={{onTapStart}}
          @onTap={{onTap}}
          @onTapCancel={{onTapCancel}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    await stepFrames(50);
    assert.strictEqual(opacity.get(), 1);
    assert.strictEqual(onTapStart.callCount, 1);

    await stepFrames(550);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(opacity.get(), 0.5);
    assert.strictEqual(onTap.callCount, 1);
    assert.strictEqual(onTapCancel.callCount, 0);
  });

  test('hold: early release fires onTapCancel', async function (assert) {
    const onTap = spy();
    const onTapCancel = spy();
    const opacity = motionValue(0.5);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @tap={{hash hold=0.5}}
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
          @onTap={{onTap}}
          @onTapCancel={{onTapCancel}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    await stepFrames(250);
    assert.strictEqual(opacity.get(), 1);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(opacity.get(), 0.5);
    assert.strictEqual(onTap.callCount, 0);
    assert.strictEqual(onTapCancel.callCount, 1);
  });

  test('repeat: onTap fires per repeat while whileTap stays active', async function (assert) {
    const onTapStart = spy();
    const onTap = spy();
    const onTapCancel = spy();
    const opacity = motionValue(0.5);
    const history: number[] = [];
    opacity.on('change', (v) => history.push(v));

    await render(
      <template>
        <motion.div
          data-testid="el"
          @tap={{hash repeat=0.1}}
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
          @onTapStart={{onTapStart}}
          @onTap={{onTap}}
          @onTapCancel={{onTapCancel}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    await stepFrames(350);
    assert.strictEqual(onTapStart.callCount, 1);
    assert.strictEqual(onTap.callCount, 3);
    // No flicker: whileTap only switched on once
    assert.deepEqual(history, [1]);

    pointerUp(element);
    await stepFrames(300);
    assert.strictEqual(onTap.callCount, 4);
    assert.strictEqual(onTapCancel.callCount, 0);
    assert.deepEqual(history, [1, 0.5]);
  });

  test("repeat doesn't fire onTap on a disabled button", async function (assert) {
    const onTap = spy();
    await render(
      <template>
        <motion.button
          data-testid="el"
          disabled
          @tap={{hash repeat=0.1}}
          @onTap={{onTap}}
        />
      </template>,
    );
    const element = el();

    pointerDown(element);
    await stepFrames(350);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 0);
  });

  test('changing tap options between renders takes effect', async function (assert) {
    const onTap = spy();
    class State {
      @tracked count?: number;
      get tap() {
        return this.count ? { count: this.count } : undefined;
      }
    }
    const s = new State();
    await render(
      <template>
        <motion.div data-testid="el" @tap={{s.tap}} @onTap={{onTap}} />
      </template>,
    );
    const element = el();

    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 1);

    s.count = 2;
    await settled();
    await nextFrame();
    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 1);
    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 2);

    s.count = undefined;
    await settled();
    await nextFrame();
    await stepFrames(500);
    pointerDown(element);
    pointerUp(element);
    await stepFrames(50);
    assert.strictEqual(onTap.callCount, 3);
  });

  test("tap isn't passed to the DOM", async function (assert) {
    const noop = () => {};
    await render(
      <template>
        <motion.div data-testid="el" @tap={{hash count=2}} @onTap={{noop}} />
      </template>,
    );
    assert.false(el().hasAttribute('tap'));
  });
});

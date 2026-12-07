// Ported from framer-motion/src/value/__tests__/use-motion-value.test.tsx,
// value/__tests__/motion-value.test.ts and value/__tests__/unwrap-value.test.ts (MIT)
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { frame, MotionValue, resolveMotionValue } from 'motion-dom';
import { animate, motion, motionValue, useMotionValue } from 'ember-motion';
import { transformOf, wait } from './-utils.ts';

module('ported(react) hooks | useMotionValue', function (hooks) {
  setupRenderingTest(hooks);

  test('sets initial value', async function (assert) {
    class Demo extends Component {
      x = useMotionValue(100, this);
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    await render(<template><Demo /></template>);
    assert.strictEqual(
      transformOf(this.element.firstElementChild),
      'translateX(100px)',
    );
  });

  test('can be set manually', async function (assert) {
    class Demo extends Component {
      x = useMotionValue(100, this);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        this.x.set(500);
      }
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    await render(<template><Demo /></template>);
    assert.strictEqual(
      transformOf(this.element.firstElementChild),
      'translateX(500px)',
    );
  });

  test('accepts new motion values', async function (assert) {
    const a = motionValue(0);
    const b = motionValue(5);
    class State {
      @tracked x = a;
    }
    const state = new State();
    await render(<template><motion.div @style={{hash x=state.x}} /></template>);
    assert.strictEqual(transformOf(this.element.firstElementChild), 'none');

    state.x = b;
    await settled();
    assert.strictEqual(
      transformOf(this.element.firstElementChild),
      'translateX(5px)',
    );
  });

  test('fires callbacks', async function (assert) {
    let calls = 0;
    class Demo extends Component {
      x = useMotionValue(100, this);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        this.x.on('change', () => calls++);
        this.x.set(500);
      }
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    await render(<template><Demo /></template>);
    assert.ok(calls > 0);
  });

  test('is destroyed with its owner', async function (assert) {
    class State {
      @tracked show = true;
    }
    const state = new State();
    let x!: MotionValue<number>;
    let destroyed = false;
    class Demo extends Component {
      x = useMotionValue(100, this);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        x = this.x;
        this.x.on('destroy', () => (destroyed = true));
      }
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    assert.false(destroyed);
    state.show = false;
    await settled();
    assert.true(destroyed);
    assert.ok(x);
  });
});

module('ported(react) hooks | motionValue x animate', function () {
  test('animationStart event fires', function (assert) {
    const value = motionValue(0);
    let calls = 0;
    value.on('animationStart', () => calls++);
    assert.strictEqual(calls, 0);
    animate(value, 2);
    assert.strictEqual(calls, 1);
    value.stop();
  });

  test('animationCancel event fires', function (assert) {
    const value = motionValue(0);
    let calls = 0;
    value.on('animationCancel', () => calls++);
    assert.strictEqual(calls, 0);
    animate(value, 1);
    animate(value, 2);
    assert.strictEqual(calls, 1);
    value.stop();
  });

  test('animationComplete event fires', async function (assert) {
    const value = motionValue(0);
    let calls = 0;
    value.on('animationComplete', () => calls++);
    assert.strictEqual(calls, 0);
    animate(value, 1, { duration: 0.01 });
    await wait(100);
    assert.strictEqual(calls, 1);
  });

  test('When all change listeners removed, stop animation', async function (assert) {
    const value = motionValue(0);
    const unsubscribeA = value.on('change', (latest) => latest);
    const unsubscribeB = value.on('change', (latest) => latest);

    animate(value, 100);
    assert.true(value.isAnimating());

    unsubscribeA();
    assert.true(value.isAnimating());
    unsubscribeB();

    await new Promise<void>((resolve) => frame.postRender(() => resolve()));
    assert.false(value.isAnimating());
  });
});

module('ported(react) hooks | resolveMotionValue', function () {
  test('should leave non-motion values alone', function (assert) {
    const value = { test: 'foo' };
    assert.strictEqual(resolveMotionValue(value as never), value as never);
    assert.strictEqual(resolveMotionValue(4), 4);
  });

  test('should unwrap a motion value', function (assert) {
    assert.strictEqual(resolveMotionValue(new MotionValue(3)), 3);
    const value = { test: 'bar' };
    assert.strictEqual(
      resolveMotionValue(new MotionValue(value as never) as never),
      value as never,
    );
  });
});

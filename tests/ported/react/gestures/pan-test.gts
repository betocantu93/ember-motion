/**
 * Ported from framer-motion src/gestures/__tests__/pan.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { MotionConfig, motion } from 'ember-motion';
import type { PanInfo } from 'motion-dom';
import {
  deferred,
  drag,
  dragFrame,
  mockPagePoint,
  nextFrame,
  pointerDown,
  pointerMove,
  pointerUp,
  spy,
} from './-utils.ts';

const el = () => document.querySelector('[data-testid="el"]') as HTMLElement;

module('react | gestures | pan', function (hooks) {
  setupRenderingTest(hooks);

  test("pan handlers aren't frozen at pan session start", async function (assert) {
    let count = 0;
    const onPanEnd = deferred<void>();
    /** New handlers each render, capturing that render's `increment`. */
    class State {
      @tracked increment = 0;
      get onPanStart() {
        const increment = this.increment;
        return () => {
          count += increment;
          this.increment = 2;
        };
      }
      get onPan() {
        const increment = this.increment;
        return () => (count += increment);
      }
      get onPanEnd() {
        const increment = this.increment;
        return () => {
          count += increment;
          onPanEnd.resolve();
        };
      }
    }
    const s = new State();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @onPanStart={{s.onPanStart}}
            @onPan={{s.onPan}}
            @onPanEnd={{s.onPanEnd}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(el()).to(100, 100);
    await dragFrame.postRender();
    await pointer.to(50, 50);
    await dragFrame.postRender();
    pointer.end();
    await onPanEnd.promise;

    assert.true(count > 0, `count is ${count}`);
  });

  test('onPanStart fires before onPan', async function (assert) {
    const events: string[] = [];
    const onPanEnd = deferred<void>();
    const start = () => events.push('start');
    const pan = () => events.push('pan');
    const end = () => {
      events.push('end');
      onPanEnd.resolve();
    };
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @onPanStart={{start}}
            @onPan={{pan}}
            @onPanEnd={{end}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(el()).to(100, 100);
    await dragFrame.postRender();
    pointer.end();
    await onPanEnd.promise;

    const startIndex = events.indexOf('start');
    const firstPanIndex = events.indexOf('pan');
    assert.true(startIndex >= 0);
    assert.true(firstPanIndex >= 0);
    assert.true(startIndex < firstPanIndex);
  });

  test("onPanEnd doesn't fire unless onPanStart has", async function (assert) {
    const onPanStart = spy();
    const onPanEnd = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @onPanStart={{onPanStart}}
            @onPanEnd={{onPanEnd}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(el()).to(1, 1);
    await dragFrame.postRender();
    pointer.end();
    assert.strictEqual(onPanStart.callCount, 0);
    assert.strictEqual(onPanEnd.callCount, 0);
  });

  test('velocity includes a pointermove that arrives in the same frame as pointerup', async function (assert) {
    let now = 0;
    const realNow = performance.now;
    const pos = { x: 0, y: 0 };
    const transformPagePoint = () => pos;
    const onPanEnd = deferred<PanInfo>();
    const end = (_: PointerEvent, info: PanInfo) => onPanEnd.resolve(info);

    await render(
      <template>
        <MotionConfig @transformPagePoint={{transformPagePoint}}>
          <motion.div data-testid="el" @onPanEnd={{end}} />
        </MotionConfig>
      </template>,
    );

    try {
      await nextFrame();
      performance.now = () => now;
      pointerDown(el());

      now = 1000;
      pos.x = 10;
      pointerMove(document.body);
      await nextFrame();

      now = 1050;
      pos.x = 60;
      pointerMove(document.body);
      pointerUp(el());

      const { offset, velocity } = await onPanEnd.promise;
      assert.strictEqual(offset.x, 60);
      // 50px between the last two moves, 50ms apart
      assert.strictEqual(velocity.x, 1000);
    } finally {
      performance.now = realNow;
    }
  });
});

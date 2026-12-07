// Ported from framer-motion/src/utils/__tests__/use-animation-frame.test.tsx and
// utils/__tests__/use-motion-value-event.test.tsx (MIT)
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { MotionGlobalConfig } from 'motion-utils';
import {
  useAnimationFrame,
  useMotionValue,
  useMotionValueEvent,
} from 'ember-motion';
import { stepFrames } from './-utils.ts';

module('ported(react) hooks | useAnimationFrame', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(function () {
    MotionGlobalConfig.useManualTiming = false;
  });

  test('Fires every animation frame', async function (assert) {
    /**
     * Step three 60fps frames on Motion's clock. Real frames still fire
     * between steps, but at the same time, so the last call is the third
     * stepped frame.
     */
    MotionGlobalConfig.useManualTiming = true;
    const timesSinceStart: number[] = [];
    class Demo extends Component {
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        useAnimationFrame(this, (timeSinceStart) =>
          timesSinceStart.push(timeSinceStart),
        );
      }
    }
    await render(<template><Demo /></template>);

    await stepFrames((3 * 1000) / 60);

    const totalFrameCount = timesSinceStart[timesSinceStart.length - 1]!;
    assert.strictEqual(timesSinceStart[0], 0);
    assert.ok(totalFrameCount > 25, `${totalFrameCount} > 25`);
    /**
     * A real frame may run (at the frozen manual time) before the first
     * stepped frame, starting the clock one frame earlier than in jsdom,
     * so three frames can add up to exactly 50ms.
     */
    assert.ok(totalFrameCount <= 50, `${totalFrameCount} <= 50`);
  });

  test('Updates callback', async function (assert) {
    /**
     * React passes a new callback on re-render. In Ember the callback reads
     * the component's latest args, so it sees the new increment.
     */
    class State {
      @tracked increment = 1;
    }
    const state = new State();
    const output: number[] = [0];
    let changedAt = -1;

    const done = new Promise<void>((resolve) => {
      class Demo extends Component<{ Args: { increment: number } }> {
        constructor(owner: unknown, args: { increment: number }) {
          super(owner as never, args);
          useAnimationFrame(this, () => {
            output.push(output[output.length - 1]! + this.args.increment);
            if (
              changedAt >= 0 &&
              output[output.length - 1]! > output[changedAt]! + 4
            )
              resolve();
          });
        }
      }
      void render(
        <template><Demo @increment={{state.increment}} /></template>,
      ).then(() => {
        changedAt = output.length - 1;
        state.increment = 2;
      });
    });
    await done;
    await settled();

    const after = output.slice(changedAt);
    const steps = after.slice(1).map((v, i) => v - after[i]!);
    assert.true(steps.length >= 3);
    assert.true(
      steps.every((step) => step === 2),
      `steps after the change: ${steps.join(',')}`,
    );
  });

  test('stops when its owner is destroyed', async function (assert) {
    class State {
      @tracked show = true;
    }
    const state = new State();
    let calls = 0;
    class Demo extends Component {
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        useAnimationFrame(this, () => calls++);
      }
    }
    await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    await new Promise((resolve) => requestAnimationFrame(resolve));
    state.show = false;
    await settled();
    const count = calls;
    await new Promise((resolve) => requestAnimationFrame(resolve));
    await new Promise((resolve) => requestAnimationFrame(resolve));
    assert.strictEqual(calls, count);
  });
});

module('ported(react) hooks | useMotionValueEvent', function (hooks) {
  setupRenderingTest(hooks);

  test('useMotionValueEvent infers type for change callback', async function (assert) {
    let latestHalf = 0;
    class Demo extends Component {
      x = useMotionValue(0);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        useMotionValueEvent(
          this,
          this.x,
          'change',
          (latest) => (latestHalf = latest / 2),
        );
        this.x.set(10);
      }
    }
    await render(<template><Demo /></template>);
    assert.strictEqual(latestHalf, 5);
  });
});

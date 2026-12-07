// Ported from motion-vue/packages/motion/src/value/__tests__/use-transform.test.tsx (MIT)
//
// Vue's `useTransform` accepts a reactive `inputRange` ref. The Ember idiom
// for a changing range is a `@cached` getter that creates a new transform.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import {
  motion,
  motionValue,
  useTransform,
  type MotionValue,
} from 'ember-motion';

const delay = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

type Accelerate = NonNullable<MotionValue['accelerate']> & {
  times: number[];
  keyframes: unknown[];
  ease: unknown;
  isTransformed?: boolean;
  factory: unknown;
};

const accelerateOf = (value: MotionValue) =>
  value.accelerate as Accelerate | undefined;

const mockAccelerate = (extra: object = {}) =>
  ({
    factory: () => ({ stop: () => {} }),
    times: [0, 1],
    keyframes: [0, 1],
    ease: (v: number) => v,
    duration: 1,
    ...extra,
  }) as never;

module('ported(vue) hooks | useTransform', function (hooks) {
  setupRenderingTest(hooks);

  test('should support a changing inputRange (single output)', async function (assert) {
    const x = motionValue(50);
    let opacity!: MotionValue<number>;
    class Demo extends Component<{ Args: { inputRange: number[] } }> {
      @cached get opacity() {
        return (opacity = useTransform(x, this.args.inputRange, [0, 1]));
      }
      <template><motion.div @style={{hash opacity=this.opacity}} /></template>
    }
    class State {
      @tracked inputRange = [0, 100];
    }
    const state = new State();
    await render(
      <template><Demo @inputRange={{state.inputRange}} /></template>,
    );

    await delay(50);
    assert.strictEqual(opacity.get(), 0.5);

    // Change input range
    state.inputRange = [0, 50];
    await settled();
    await delay(50);
    assert.strictEqual(opacity.get(), 1);
    assert.strictEqual(
      (this.element.firstElementChild as HTMLElement).style.opacity,
      '1',
    );
  });

  module('accelerate propagation', function () {
    test('should propagate accelerate config from input to output for range transform', function (assert) {
      const x = motionValue(0);
      const accelerate = mockAccelerate();
      x.accelerate = accelerate;

      const opacity = useTransform(x, [0, 1], [0, 1]);

      const result = accelerateOf(opacity)!;
      assert.ok(result);
      assert.deepEqual(result.times, [0, 0, 1, 1]);
      assert.deepEqual(result.keyframes, [0, 0, 1, 1]);
      assert.true(result.isTransformed);
      assert.strictEqual(result.factory, (accelerate as Accelerate).factory);
    });

    test('should not propagate accelerate when transformer is a function', function (assert) {
      const x = motionValue(0);
      x.accelerate = mockAccelerate();
      const doubled = useTransform(x, (v: number) => v * 2);
      assert.strictEqual(doubled.accelerate, undefined);
    });

    test('should not propagate accelerate when clamp is false', function (assert) {
      const x = motionValue(0);
      x.accelerate = mockAccelerate();
      const opacity = useTransform(x, [0, 1], [0, 1], { clamp: false });
      assert.strictEqual(opacity.accelerate, undefined);
    });

    test('should not propagate accelerate when a mixer is provided', function (assert) {
      const x = motionValue(0);
      x.accelerate = mockAccelerate();
      const filter = useTransform(x, [0, 1], ['blur(0px)', 'blur(10px)'], {
        mixer: () => () => 'blur(5px)',
      });
      assert.strictEqual(filter.accelerate, undefined);
    });

    test('should not propagate accelerate when already transformed', function (assert) {
      const x = motionValue(0);
      x.accelerate = mockAccelerate({ isTransformed: true });
      const opacity = useTransform(x, [0, 1], [0, 1]);
      assert.strictEqual(opacity.accelerate, undefined);
    });

    test('should use the given inputRange values as times', function (assert) {
      const x = motionValue(0);
      x.accelerate = mockAccelerate();
      const opacity = useTransform(x, [0, 100], [0, 1]);
      const result = accelerateOf(opacity)!;
      assert.ok(result);
      assert.deepEqual(result.times, [0, 0, 100, 1]);
      assert.deepEqual(result.keyframes, [0, 0, 1, 1]);
    });

    test('should pad an ease array to match the endpoint times', function (assert) {
      const easeFn = (v: number) => v;
      const x = motionValue(0);
      x.accelerate = mockAccelerate({ ease: easeFn });
      const opacity = useTransform(x, [0, 1], [0, 1], { ease: [easeFn] });
      assert.deepEqual(accelerateOf(opacity)!.ease, [easeFn, easeFn]);
    });
  });

  module('multi-output transform', function () {
    test('should transform single input to multiple outputs', function (assert) {
      const x = motionValue(0);
      const result = useTransform(x, [0, 100], {
        opacity: [0, 1],
        scale: [0.5, 1],
      });
      assert.ok('opacity' in result);
      assert.ok('scale' in result);
      assert.strictEqual(result.opacity.get(), 0);
      assert.strictEqual(result.scale.get(), 0.5);
    });

    test('should update multiple outputs when input changes', async function (assert) {
      const x = motionValue(0);
      const result = useTransform(x, [0, 100], {
        opacity: [0, 1],
        scale: [0.5, 1],
      });

      x.set(50);
      await delay(50);
      assert.strictEqual(result.opacity.get(), 0.5);
      assert.strictEqual(result.scale.get(), 0.75);

      x.set(100);
      await delay(50);
      assert.strictEqual(result.opacity.get(), 1);
      assert.strictEqual(result.scale.get(), 1);
    });

    test('should support a changing inputRange with multi-output', async function (assert) {
      const x = motionValue(50);
      let result!: { opacity: MotionValue<number>; scale: MotionValue<number> };
      class Demo extends Component<{ Args: { inputRange: number[] } }> {
        @cached get map() {
          return (result = useTransform(x, this.args.inputRange, {
            opacity: [0, 1],
            scale: [0.5, 1],
          }));
        }
        <template>
          <motion.div
            @style={{hash opacity=this.map.opacity scale=this.map.scale}}
          />
        </template>
      }
      class State {
        @tracked inputRange = [0, 100];
      }
      const state = new State();
      await render(
        <template><Demo @inputRange={{state.inputRange}} /></template>,
      );

      await delay(50);
      assert.strictEqual(result.opacity.get(), 0.5);
      assert.strictEqual(result.scale.get(), 0.75);

      // Change input range
      state.inputRange = [0, 50];
      await settled();
      await delay(50);
      assert.strictEqual(result.opacity.get(), 1);
      assert.strictEqual(result.scale.get(), 1);
    });

    test('should work with transform options (clamp)', function (assert) {
      const x = motionValue(150);
      const result = useTransform(
        x,
        [0, 100],
        { opacity: [0, 1], scale: [0.5, 1] },
        { clamp: true },
      );
      // Values should be clamped
      assert.strictEqual(result.opacity.get(), 1);
      assert.strictEqual(result.scale.get(), 1);
    });

    test('should work with transform options (clamp: false)', function (assert) {
      const x = motionValue(150);
      const result = useTransform(
        x,
        [0, 100],
        { opacity: [0, 1], scale: [0.5, 1] },
        { clamp: false },
      );
      // Values should extrapolate beyond range
      assert.true(result.opacity.get() > 1);
      assert.true(result.scale.get() > 1);
    });

    test('should work in Motion component', async function (assert) {
      class Demo extends Component {
        x = motionValue(0);
        transformed = useTransform(this.x, [0, 100], {
          opacity: [0, 1],
          scale: [0.5, 1],
        });
        constructor(owner: unknown, args: object) {
          super(owner as never, args);
          // Vue sets it in onMounted.
          requestAnimationFrame(() => this.x.set(100));
        }
        <template>
          <motion.div
            @style={{hash
              opacity=this.transformed.opacity
              scale=this.transformed.scale
              x=this.x
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      await delay(100);
      assert.strictEqual(
        (this.element.firstElementChild as HTMLElement).style.opacity,
        '1',
      );
    });

    test('should handle non-numeric output ranges', async function (assert) {
      const x = motionValue(0);
      const result = useTransform(x, [0, 100], {
        backgroundColor: ['#000000', '#ffffff'],
        borderRadius: ['0px', '10px'],
      });

      // Colors are converted to rgba format
      assert.strictEqual(result.backgroundColor.get(), 'rgba(0, 0, 0, 1)');
      assert.strictEqual(result.borderRadius.get(), '0px');

      x.set(50);
      await delay(50);
      // At 50%, should be middle gray
      assert.strictEqual(
        result.backgroundColor.get(),
        'rgba(180, 180, 180, 1)',
      );
      assert.strictEqual(result.borderRadius.get(), '5px');
    });
  });
});

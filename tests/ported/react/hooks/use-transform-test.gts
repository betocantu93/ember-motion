// Ported from framer-motion/src/value/__tests__/use-transform.test.tsx and
// value/__tests__/issue-2280.test.tsx (MIT)
//
// React re-runs `useTransform` with new arguments on re-render. The Ember
// idiom is a `@cached` getter that creates a new transform when its
// arguments change; `<motion.div @style>` accepts the new motion value.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { cancelFrame, frame } from 'motion-dom';
import {
  motion,
  motionValue,
  useMotionTemplate,
  useMotionValue,
  useTransform,
  type MotionValue,
} from 'ember-motion';
import { nextFrame, transformOf } from './-utils.ts';

const styleOf = (element: Element | null | undefined) =>
  (element as HTMLElement).style;

module('ported(react) hooks | useTransform', function (hooks) {
  setupRenderingTest(hooks);

  module('as function', function () {
    test('sets initial value', async function (assert) {
      class Demo extends Component {
        x = useMotionValue(100);
        y = useTransform(this.x, (v: number) => -v);
        <template><motion.div @style={{hash x=this.x y=this.y}} /></template>
      }
      await render(<template><Demo /></template>);
      assert.strictEqual(
        transformOf(this.element.firstElementChild),
        'translateX(100px) translateY(-100px)',
      );
    });
  });

  module('as function with multiple values', function () {
    test('sets initial value', async function (assert) {
      class Demo extends Component {
        x = useMotionValue(4);
        y = useMotionValue('5px');
        z = useTransform(
          [this.x, this.y] as MotionValue[],
          ([latestX, latestY]) =>
            (latestX as number) * parseFloat(latestY as string),
        );
        <template>
          <motion.div @style={{hash x=this.x y=this.y z=this.z}} />
        </template>
      }
      await render(<template><Demo /></template>);
      assert.strictEqual(
        transformOf(this.element.firstElementChild),
        'translateX(4px) translateY(5px) translateZ(20px)',
      );
    });
  });

  module('as function with no passed MotionValues', function () {
    test('sets initial value', async function (assert) {
      const x = motionValue(4);
      class Demo extends Component {
        x = x;
        y = useMotionValue('5px');
        z = useTransform(() => x.get() * parseFloat(this.y.get()));
        <template>
          <motion.div @style={{hash x=this.x y=this.y z=this.z}} />
        </template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(
        transformOf(element),
        'translateX(4px) translateY(5px) translateZ(20px)',
      );

      x.set(5);
      await nextFrame();
      assert.strictEqual(
        transformOf(element),
        'translateX(5px) translateY(5px) translateZ(25px)',
      );
    });
  });

  module('as input/output range', function () {
    test('sets initial value', async function (assert) {
      class Demo extends Component {
        x = useMotionValue(100);
        opacity = useTransform(this.x, [0, 200], [0, 1]);
        <template>
          <motion.div @style={{hash x=this.x opacity=this.opacity}} />
        </template>
      }
      await render(<template><Demo /></template>);
      assert.strictEqual(
        styleOf(this.element.firstElementChild).opacity,
        '0.5',
      );
    });

    test('responds to manual setting from parent value', async function (assert) {
      let x!: MotionValue<number>;
      class Demo extends Component {
        x = (x = useMotionValue(100));
        opacity = useTransform(this.x, [0, 200], [0, 1]);
        <template>
          <motion.div @style={{hash x=this.x opacity=this.opacity}} />
        </template>
      }
      await render(<template><Demo /></template>);
      // React sets it in an effect, after the first render.
      x.set(20);
      await nextFrame();
      assert.strictEqual(
        styleOf(this.element.firstElementChild).opacity,
        '0.1',
      );
    });

    test('updates when values change', async function (assert) {
      const x = motionValue(20);
      let o = motionValue(0);
      class Demo extends Component<{
        Args: { a?: number; b?: number; c?: number; d?: number };
      }> {
        @cached get opacity() {
          const { a = 0, b = 100, c = 0, d = 1 } = this.args;
          return (o = useTransform(x, [a, b], [c, d]));
        }
        <template>
          <motion.div @style={{hash x=x opacity=this.opacity}} />
        </template>
      }
      class State {
        @tracked b?: number;
        @tracked d?: number;
      }
      const state = new State();
      await render(<template><Demo @b={{state.b}} @d={{state.d}} /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(styleOf(element).opacity, '0.2');

      state.b = 50;
      await settled();
      await nextFrame();
      assert.strictEqual(styleOf(element).opacity, '0.4');

      state.d = 0.5;
      await settled();
      await nextFrame();
      assert.strictEqual(styleOf(element).opacity, '0.2');

      x.set(40);
      await new Promise((resolve) => setTimeout(resolve, 20));
      assert.strictEqual(o.get(), 0.4);
    });
  });

  test('is correctly typed', async function (assert) {
    class Demo extends Component {
      x = useMotionValue(0);
      y = useTransform(this.x, [0, 1], ['0px', '1px']);
      z = useTransform(this.x, (v: number) => v * 2);
      <template>
        <motion.div @style={{hash x=this.x y=this.y z=this.z}} />
      </template>
    }
    await render(<template><Demo /></template>);
    assert.ok(this.element.firstElementChild);
  });

  test('frame scheduling', async function (assert) {
    let x!: MotionValue<number>;
    let y!: MotionValue<number>;
    class Demo extends Component {
      x = (x = useMotionValue(0));
      y = (y = useMotionValue(0));
      z = useTransform(() => this.x.get() + this.y.get());
      <template>
        <motion.div @style={{hash x=this.x y=this.y z=this.z}} />
      </template>
    }
    await render(<template><Demo /></template>);
    const element = this.element.firstElementChild;

    await new Promise<void>((resolve) => {
      const setY = () => y.set(2);
      const setX = () => {
        x.set(1);
        frame.update(setY);
      };
      const checkFrame = () => {
        assert.strictEqual(
          transformOf(element),
          'translateX(1px) translateY(2px) translateZ(3px)',
        );
        cancelFrame(setY);
        resolve();
      };
      frame.read(setX);
      frame.postRender(checkFrame);
    });
  });

  test('can be re-pointed to another `MotionValue`', async function (assert) {
    const a = motionValue(1);
    const b = motionValue(2);
    class Demo extends Component<{ Args: { target: MotionValue<number> } }> {
      @cached get x() {
        return useTransform(this.args.target, [0, 1], [0, 2], { clamp: false });
      }
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    class State {
      @tracked target = a;
    }
    const state = new State();
    await render(<template><Demo @target={{state.target}} /></template>);
    const element = this.element.firstElementChild;

    state.target = b;
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(element), 'translateX(4px)');

    state.target = a;
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(element), 'translateX(2px)');
  });

  module('CSS logical properties', function () {
    test('support numeric values with useTransform', async function (assert) {
      class Demo extends Component {
        scrollY = useMotionValue(0);
        paddingBlock = useTransform(this.scrollY, [0, 100], [0, 100]);
        <template>
          <motion.div @style={{hash paddingBlock=this.paddingBlock}} />
        </template>
      }
      await render(<template><Demo /></template>);
      assert.strictEqual(
        styleOf(this.element.firstElementChild).paddingBlock,
        '0px',
      );
    });

    test('updates paddingBlock when MotionValue changes', async function (assert) {
      const scrollY = motionValue(0);
      class Demo extends Component {
        paddingBlock = useTransform(scrollY, [0, 100], [0, 100]);
        <template>
          <motion.div @style={{hash paddingBlock=this.paddingBlock}} />
        </template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      await nextFrame();
      assert.strictEqual(styleOf(element).paddingBlock, '0px');

      scrollY.set(50);
      await nextFrame();
      assert.strictEqual(styleOf(element).paddingBlock, '50px');
    });

    test('supports other CSS logical properties', async function (assert) {
      class Demo extends Component {
        v = useMotionValue(25);
        paddingInline = useTransform(this.v, [0, 100], [0, 100]);
        marginBlock = useTransform(this.v, [0, 100], [0, 100]);
        <template>
          <motion.div
            @style={{hash
              paddingInline=this.paddingInline
              marginBlock=this.marginBlock
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      const style = styleOf(this.element.firstElementChild);
      assert.strictEqual(style.paddingInline, '25px');
      assert.strictEqual(style.marginBlock, '25px');
    });

    test('supports inset shorthand with numeric values', async function (assert) {
      class Demo extends Component {
        scrollY = useMotionValue(0);
        inset = useTransform(this.scrollY, [0, 100], [0, 100]);
        <template><motion.div @style={{hash inset=this.inset}} /></template>
      }
      await render(<template><Demo /></template>);
      assert.strictEqual(styleOf(this.element.firstElementChild).inset, '0px');
    });

    test('updates inset when MotionValue changes', async function (assert) {
      const scrollY = motionValue(0);
      class Demo extends Component {
        inset = useTransform(scrollY, [0, 100], [0, 100]);
        <template><motion.div @style={{hash inset=this.inset}} /></template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      await nextFrame();
      assert.strictEqual(styleOf(element).inset, '0px');

      scrollY.set(50);
      await nextFrame();
      assert.strictEqual(styleOf(element).inset, '50px');
    });

    test('supports other inset logical properties', async function (assert) {
      class Demo extends Component {
        v = useMotionValue(30);
        insetBlock = useTransform(this.v, [0, 100], [0, 100]);
        insetInline = useTransform(this.v, [0, 100], [0, 100]);
        <template>
          <motion.div
            @style={{hash
              insetBlock=this.insetBlock
              insetInline=this.insetInline
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      const style = styleOf(this.element.firstElementChild);
      assert.strictEqual(style.insetBlock, '30px');
      assert.strictEqual(style.insetInline, '30px');
    });
  });

  module('as output map', function () {
    test('sets initial values', async function (assert) {
      class Demo extends Component {
        x = useMotionValue(100);
        map = useTransform(this.x, [0, 200], {
          opacity: [0, 1],
          scale: [0.5, 1],
        });
        <template>
          <motion.div
            @style={{hash
              x=this.x
              opacity=this.map.opacity
              scale=this.map.scale
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(styleOf(element).opacity, '0.5');
      assert.strictEqual(transformOf(element), 'translateX(100px) scale(0.75)');
    });

    test('updates values when input changes', async function (assert) {
      const x = motionValue(100);
      class Demo extends Component {
        map = useTransform(x, [0, 200], { opacity: [0, 1], scale: [0.5, 1.5] });
        <template>
          <motion.div
            @style={{hash x=x opacity=this.map.opacity scale=this.map.scale}}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(styleOf(element).opacity, '0.5');
      assert.true(transformOf(element).includes('translateX(100px)'));

      x.set(200);
      await nextFrame();
      assert.strictEqual(styleOf(element).opacity, '1');
      assert.strictEqual(transformOf(element), 'translateX(200px) scale(1.5)');
    });

    test('works with color values', async function (assert) {
      class Demo extends Component {
        progress = useMotionValue(0.5);
        map = useTransform(this.progress, [0, 1], {
          backgroundColor: ['#ff0000', '#0000ff'],
          borderColor: ['#000000', '#ffffff'],
        });
        <template>
          <motion.div
            @style={{hash
              backgroundColor=this.map.backgroundColor
              borderColor=this.map.borderColor
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      // Colors are interpolated; browsers serialize rgba(r, g, b, 1) as rgb().
      assert.strictEqual(
        getComputedStyle(this.element.firstElementChild!).backgroundColor,
        'rgb(180, 0, 180)',
      );
    });

    test('supports transform options', async function (assert) {
      class Demo extends Component {
        x = useMotionValue(250);
        map = useTransform(
          this.x,
          [0, 200],
          { opacity: [0, 0.5] },
          { clamp: false },
        );
        <template>
          <motion.div @style={{hash opacity=this.map.opacity}} />
        </template>
      }
      await render(<template><Demo /></template>);
      // Value exceeds 0.5 because clamp is false (250/200 * 0.5 = 0.625)
      assert.strictEqual(
        styleOf(this.element.firstElementChild).opacity,
        '0.625',
      );
    });

    test('returns a motion value for each key of the output map', function (assert) {
      const x = motionValue(100);
      const result = useTransform(x, [0, 200], {
        opacity: [0, 1],
        scale: [0.5, 1],
      });
      assert.deepEqual(Object.keys(result), ['opacity', 'scale']);
    });

    test('responds to input range changes', async function (assert) {
      const x = motionValue(100);
      class Demo extends Component<{ Args: { max: number } }> {
        @cached get map() {
          return useTransform(x, [0, this.args.max], { opacity: [0, 1] });
        }
        <template>
          <motion.div @style={{hash opacity=this.map.opacity}} />
        </template>
      }
      class State {
        @tracked max = 200;
      }
      const state = new State();
      await render(<template><Demo @max={{state.max}} /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(styleOf(element).opacity, '0.5');

      state.max = 100;
      await settled();
      assert.strictEqual(styleOf(element).opacity, '1');
    });

    test('works with mixed types (string and number outputs)', async function (assert) {
      const progress = motionValue(50);
      class Demo extends Component {
        map = useTransform(progress, [0, 100], {
          filter: ['blur(10px)', 'blur(0px)'],
          scale: [0.5, 1],
          opacity: [0.5, 1],
        });
        <template>
          <motion.div
            @style={{hash
              filter=this.map.filter
              scale=this.map.scale
              opacity=this.map.opacity
            }}
          />
        </template>
      }
      await render(<template><Demo /></template>);
      const element = this.element.firstElementChild;
      assert.strictEqual(styleOf(element).filter, 'blur(5px)');
      assert.strictEqual(styleOf(element).opacity, '0.75');
      assert.strictEqual(transformOf(element), 'scale(0.75)');

      progress.set(0);
      await nextFrame();
      assert.strictEqual(styleOf(element).filter, 'blur(10px)');
      assert.strictEqual(styleOf(element).opacity, '0.5');
      assert.strictEqual(transformOf(element), 'scale(0.5)');
    });
  });

  /**
   * #3769 (in React, under Strict Mode): a source set after the derived
   * value is created, before or after it subscribes, must reach it.
   */
  module('source set after the derived value is created', function () {
    const check = async <T,>(
      assert: Assert,
      useDerived: (x: MotionValue<number>) => MotionValue<T>,
      expected: T,
    ) => {
      let x!: MotionValue<number>;
      let derived!: MotionValue<T>;
      class Demo extends Component {
        x = (x = useMotionValue(0));
        derived = (derived = useDerived(this.x));
      }
      await render(<template><Demo /></template>);
      x.set(10);
      await nextFrame();
      await nextFrame();
      assert.strictEqual(x.get(), 10);
      assert.strictEqual(derived.get(), expected);
    };

    test('useTransform(fn)', async function (assert) {
      await check(assert, (x) => useTransform(() => x.get() * 2), 20);
    });

    test('useTransform(value, fn)', async function (assert) {
      await check(assert, (x) => useTransform(x, (v: number) => v * 2), 20);
    });

    test('useTransform([values], fn)', async function (assert) {
      await check(
        assert,
        (x) => useTransform([x], ([v]) => (v as number) * 2),
        20,
      );
    });

    test('useMotionTemplate', async function (assert) {
      await check(assert, (x) => useMotionTemplate`${x}px`, '10px');
    });

    test("source set in a child's constructor, before the parent renders", async function (assert) {
      let derived!: MotionValue<number>;
      class Child extends Component<{ Args: { x: MotionValue<number> } }> {
        constructor(owner: unknown, args: { x: MotionValue<number> }) {
          super(owner as never, args);
          args.x.set(10);
        }
      }
      class Demo extends Component {
        x = useMotionValue(0);
        derived = (derived = useTransform(() => this.x.get() * 2));
        <template><Child @x={{this.x}} /></template>
      }
      await render(<template><Demo /></template>);
      await nextFrame();
      await nextFrame();
      assert.strictEqual(derived.get(), 20);
    });
  });

  /**
   * #3913: a source changed between creation and the element subscribing
   * (here from a child rendered inside the motion element) must still
   * reach the derived value and the element.
   */
  test('useTransform(fn) sees a source change made before it subscribes', async function (assert) {
    let t!: MotionValue<number>;
    class SetSource extends Component<{ Args: { v: MotionValue<number> } }> {
      constructor(owner: unknown, args: { v: MotionValue<number> }) {
        super(owner as never, args);
        args.v.set(100);
      }
    }
    class C extends Component {
      source = useMotionValue(0);
      t = (t = useTransform(() => this.source.get() + 1));
      <template>
        <motion.div data-testid="el" @style={{hash x=this.t}}>
          <SetSource @v={{this.source}} />
        </motion.div>
      </template>
    }
    await render(<template><C /></template>);
    for (let i = 0; i < 5; i++) await nextFrame();

    assert.strictEqual(t.get(), 101);
    assert.true(
      (
        this.element.querySelector('[data-testid="el"]') as HTMLElement
      ).style.transform.includes('101px'),
    );
  });
});

module('ported(react) hooks | useTransform #2280', function (hooks) {
  setupRenderingTest(hooks);

  test('combined useTransform reflects chained transform updates', async function (assert) {
    let a!: MotionValue<number>;
    let aQuarter!: MotionValue<number>;
    let result!: MotionValue<number>;
    const seen: number[][] = [];

    class Demo extends Component {
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        a = useMotionValue(0);
        const aHalf = useTransform(a, (v: number) => v / 2);
        aQuarter = useTransform(aHalf, (h: number) => h / 2);
        result = useTransform([a, aQuarter], ([av, q]) => {
          seen.push([av as number, q as number]);
          return (av as number) + (q as number);
        });
      }
    }
    await render(<template><Demo /></template>);
    await nextFrame();

    a.set(100);
    await nextFrame();

    assert.strictEqual(aQuarter.get(), 25);
    assert.strictEqual(result.get(), 125);
    assert.deepEqual(seen[seen.length - 1], [100, 25]);
  });
});

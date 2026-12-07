// Ported from framer-motion/src/value/__tests__/use-spring.test.tsx and
// value/__tests__/use-follow-value.test.tsx (MIT)
//
// `useSpring(source, options, owner)` / `useFollowValue(source, options, owner)`
// stop following `source` when `owner` is destroyed. React re-runs the hook
// with a new source on re-render; the Ember idiom is a `@cached` getter that
// creates a new value, owned by a child destroyable that's destroyed when
// the getter recomputes.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { associateDestroyableChild, destroy } from '@ember/destroyable';
import {
  motion,
  motionValue,
  useFollowValue,
  useMotionValue,
  useMotionValueEvent,
  useSpring,
  type MotionValue,
} from 'ember-motion';
import {
  countChangeSubscribers,
  nextFrame,
  setupSyncDriver,
  syncDriver,
  wait,
} from './-utils.ts';

type Follow = typeof useSpring;

const suites: [string, Follow][] = [
  ['useSpring', useSpring],
  ['useFollowValue', useFollowValue as Follow],
];

for (const [name, useFollow] of suites) {
  module(`ported(react) hooks | ${name} types`, function (hooks) {
    setupRenderingTest(hooks);

    test('can create a motion value from a number', function (assert) {
      assert.strictEqual(useFollow(0).get(), 0);
    });

    test('can create a motion value from a string with a unit', function (assert) {
      assert.strictEqual(useFollow('0%').get(), '0%');
    });

    test('can create a motion value from a number motion value', function (assert) {
      assert.strictEqual(useFollow(motionValue(0)).get(), 0);
    });

    test('can create a motion value from a string motion value with a unit', function (assert) {
      assert.strictEqual(useFollow(motionValue('0%')).get(), '0%');
    });
  });

  for (const unit of [undefined, '%']) {
    const createValue = (num: number) =>
      (unit ? `${num}${unit}` : num) as number;
    const parseTestValue = (val: string | number): number =>
      typeof val === 'string' ? parseFloat(val) : val;
    const formatOutput = (num: number) =>
      unit ? `${Math.round(num)}${unit}` : Math.round(num);

    module(
      `ported(react) hooks | ${name} ${unit ? `with ${unit}` : 'with numbers'}`,
      function (hooks) {
        setupRenderingTest(hooks);
        setupSyncDriver(hooks);

        test('can create a motion value from a number', async function (assert) {
          let demo!: Demo;
          class Demo extends Component {
            x = useMotionValue(createValue(0));
            spring = useFollow(this.x, undefined, this);
            constructor(owner: unknown, args: object) {
              super(owner as never, args);
              demo = this;
            }
          }
          await render(<template><Demo /></template>);

          const resolved = await new Promise((resolve) => {
            demo.spring.on('change', (v) => resolve(v));
            demo.x.set(createValue(100));
          });

          assert.notStrictEqual(resolved, createValue(0));
          assert.notStrictEqual(resolved, createValue(100));
        });

        test(`creates a ${name === 'useSpring' ? 'spring that animates to the subscribed motion value' : 'spring animation when type is spring'}`, async function (assert) {
          const output: Array<string | number> = [];
          let demo!: Demo;
          class Demo extends Component {
            x = useMotionValue(createValue(0));
            y = useFollow(
              this.x,
              {
                ...(name === 'useFollowValue' ? { type: 'spring' } : {}),
                driver: syncDriver(10),
              } as never,
              this,
            );
            constructor(owner: unknown, args: object) {
              super(owner as never, args);
              demo = this;
            }
          }
          await render(<template><Demo /></template>);

          const resolved = await new Promise<Array<string | number>>(
            (resolve) => {
              demo.y.on('change', (v) => {
                if (output.length >= 10) {
                  resolve(output);
                } else {
                  output.push(formatOutput(parseTestValue(v)));
                }
              });
              demo.x.set(createValue(100));
            },
          );

          const testNear = (
            value: string | number,
            expected: number,
            deviation = 2,
          ) => {
            const numValue = parseTestValue(value);
            assert.true(
              numValue >= expected - deviation &&
                numValue <= expected + deviation,
              `${numValue} is near ${expected}`,
            );
          };

          testNear(resolved[0]!, 0);
          testNear(resolved[4]!, 10);
          testNear(resolved[8]!, 30);
        });

        test('will not animate if jumped (immediate)', async function (assert) {
          const output: Array<string | number> = [];
          let demo!: Demo;
          class Demo extends Component {
            x = useMotionValue(createValue(0));
            y = useFollow(this.x, { driver: syncDriver(10) } as never, this);
            constructor(owner: unknown, args: object) {
              super(owner as never, args);
              demo = this;
            }
          }
          await render(<template><Demo /></template>);

          demo.y.on('change', (v) => {
            if (output.length < 10)
              output.push(formatOutput(parseTestValue(v)));
          });
          demo.y.jump(createValue(100));
          await wait(100);

          assert.deepEqual(output, [createValue(100)]);
        });

        test('unsubscribes when attached to a new value', async function (assert) {
          const a = motionValue(createValue(0));
          const b = motionValue(createValue(0));
          class Demo extends Component<{
            Args: { target: MotionValue<number> };
          }> {
            scope?: object;
            // Like a React render, each new target replaces the last scope.
            /* eslint-disable ember/no-side-effects */
            @cached get y() {
              if (this.scope) destroy(this.scope);
              this.scope = associateDestroyableChild(this, {});
              return useFollow(this.args.target, undefined, this.scope);
            }
            /* eslint-enable ember/no-side-effects */
            <template><motion.div @style={{hash y=this.y}} /></template>
          }
          class State {
            @tracked target = a;
          }
          const state = new State();
          await render(<template><Demo @target={{state.target}} /></template>);
          for (const target of [b, a, b, a, a]) {
            state.target = target;
            await settled();
          }

          assert.strictEqual(countChangeSubscribers(a), 1);
        });
      },
    );
  }

  module(`ported(react) hooks | ${name} animation events`, function (hooks) {
    setupRenderingTest(hooks);

    const renderFollower = async (options: object) => {
      let demo!: Demo;
      class Demo extends Component {
        x = useMotionValue(0);
        animatedX = useFollow(this.x, options as never, this);
        constructor(owner: unknown, args: object) {
          super(owner as never, args);
          demo = this;
        }
      }
      await render(<template><Demo /></template>);
      return demo;
    };

    test('triggers animationStart event when animation begins', async function (assert) {
      const demo = await renderFollower({
        type: 'spring',
        stiffness: 100,
        damping: 10,
      });
      const started = new Promise<boolean>((resolve) =>
        useMotionValueEvent(demo, demo.animatedX, 'animationStart', () =>
          resolve(true),
        ),
      );
      // React sets it in an effect, after mounting.
      demo.x.set(100);
      assert.true(await started);
    });

    test('triggers animationComplete event when animation finishes', async function (assert) {
      const demo = await renderFollower({
        type: 'spring',
        stiffness: 1000,
        damping: 50,
      });
      const completed = new Promise<boolean>((resolve) =>
        useMotionValueEvent(demo, demo.animatedX, 'animationComplete', () =>
          resolve(true),
        ),
      );
      demo.x.set(100);
      assert.true(await completed);
    });
  });
}

module(
  'ported(react) hooks | useSpring skipInitialAnimation',
  function (hooks) {
    setupRenderingTest(hooks);
    setupSyncDriver(hooks);

    test('skips animation on first source change when skipInitialAnimation is true', async function (assert) {
      const output: number[] = [];
      let demo!: Demo;
      class Demo extends Component {
        x = useMotionValue(0);
        y = useSpring(
          this.x,
          { skipInitialAnimation: true, driver: syncDriver(10) } as never,
          this,
        );
        constructor(owner: unknown, args: object) {
          super(owner as never, args);
          demo = this;
        }
      }
      await render(<template><Demo /></template>);
      demo.y.on('change', (v) => output.push(Math.round(v)));

      // Simulate scroll restoration: source jumps to 100
      demo.x.set(100);
      await wait(100);

      // Should jump directly to 100, no intermediate values
      assert.deepEqual(output, [100]);
    });
  },
);

/**
 * #3913: a source changed after the spring is created but before the
 * element renders (here from a child's constructor) must still be followed.
 */
module(
  'ported(react) hooks | source changed before useSpring attaches',
  function (hooks) {
    setupRenderingTest(hooks);

    class SetSource extends Component<{ Args: { v: MotionValue<number> } }> {
      constructor(owner: unknown, args: { v: MotionValue<number> }) {
        super(owner as never, args);
        args.v.set(100);
      }
    }

    test('follows the change', async function (assert) {
      let spring!: MotionValue<number>;
      class C extends Component {
        source = useMotionValue(0);
        spring = (spring = useSpring(
          this.source,
          { duration: 0.01 } as never,
          this,
        ));
        <template>
          <motion.div @style={{hash x=this.spring}}>
            <SetSource @v={{this.source}} />
          </motion.div>
        </template>
      }
      await render(<template><C /></template>);
      await waitUntil(() => spring.get() === 100, { timeout: 2000 });
      assert.strictEqual(spring.get(), 100);
    });

    test('jumps to the change with skipInitialAnimation', async function (assert) {
      let spring!: MotionValue<number>;
      class C extends Component {
        source = useMotionValue(0);
        spring = (spring = useSpring(
          this.source,
          { skipInitialAnimation: true },
          this,
        ));
        <template><SetSource @v={{this.source}} /></template>
      }
      await render(<template><C /></template>);
      await nextFrame();

      assert.strictEqual(spring.get(), 100);
      assert.false(spring.isAnimating());
    });
  },
);

module(
  'ported(react) hooks | useFollowValue with different transition types',
  function () {
    test('accepts spring configuration', function (assert) {
      const x = useFollowValue(0, {
        type: 'spring',
        stiffness: 300,
        damping: 20,
        mass: 1,
      });
      assert.strictEqual(x.get(), 0);
    });

    test('accepts tween configuration', function (assert) {
      const x = useFollowValue(0, {
        type: 'tween',
        duration: 0.5,
        ease: 'easeInOut',
      });
      assert.strictEqual(x.get(), 0);
    });

    test('accepts delay configuration', function (assert) {
      const x = useFollowValue(0, { type: 'spring', delay: 0.5 });
      assert.strictEqual(x.get(), 0);
    });
  },
);

module('ember-motion | useSpring | types', function () {
  // A literal argument must not narrow the value's type: these calls only
  // compile when `useSpring(0)` is a MotionValue<number>.
  test('a value made from a literal takes any number or string', function (assert) {
    const spring = useSpring(0);
    spring.jump(36);
    const follow = useFollowValue(1, { type: 'tween' });
    follow.jump(0.06);
    const unit = useSpring('0px');
    unit.jump('12px');
    assert.deepEqual(
      [spring.get(), follow.get(), unit.get()],
      [36, 0.06, '12px'],
    );
  });
});

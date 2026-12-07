/* eslint-disable @typescript-eslint/no-explicit-any, @typescript-eslint/no-unnecessary-type-assertion, @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-call, @typescript-eslint/no-unsafe-member-access -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/variant.test.tsx (MIT).
 *
 * `motion.create(Fragment)` has no Ember equivalent (a modifier needs an
 * element), so it's replaced by a `<motion.div>` wrapper. Suspense
 * boundaries that mount a child late are replaced by `{{#if}}`.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { array, hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import {
  frame,
  frameData,
  motion,
  MotionConfig,
  MotionGlobalConfig,
  motionValue,
  stagger,
} from 'ember-motion';
import { visualElementStore, type Variants } from 'motion-dom';
import {
  byTestId,
  deferred,
  nextFrame,
  pointerDown,
  pointerEnter,
  pointerUp,
  setupManualTiming,
  spy,
  stepFrames,
  wait,
} from './-utils.ts';

const opacityOf = (element: Element) => getComputedStyle(element).opacity;
const transformOf = (element: Element) =>
  (element as HTMLElement).style.transform || 'none';

module('ported(react) | motion | animate prop as variant', function (hooks) {
  setupRenderingTest(hooks);
  setupManualTiming(hooks);

  test('animates to set variant', async function (assert) {
    const variants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 100, transition: { type: false } },
    };
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const onComplete = () => resolve(x.get());
    await render(
      <template>
        <motion.div
          @animate="visible"
          @variants={{variants}}
          @style={{hash x=x}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 100);
  });

  test('fires onAnimationStart when animation begins', async function (assert) {
    const onStart = spy();
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate="visible"
          @transition={{hash type=false}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.strictEqual(onStart.calls.length, 1);
  });

  test('fires onAnimationStart with the animation definition', async function (assert) {
    const onStart = spy();
    const { promise, resolve } = deferred();
    const onComplete = () => resolve(undefined);
    await render(
      <template>
        <motion.div
          @animate="visible"
          @transition={{hash type=false}}
          @onAnimationStart={{onStart}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.deepEqual(
      onStart.calls.map(([definition]) => definition),
      ['visible'],
    );
  });

  test('child animates to set variant', async function (assert) {
    const variants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 100, transition: { type: false } },
    };
    const childVariants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 50, transition: { type: false } },
    };
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const onComplete = () => resolve(x.get());
    await render(
      <template>
        <motion.div
          @animate="visible"
          @variants={{variants}}
          @onAnimationComplete={{onComplete}}
        >
          <motion.div @variants={{childVariants}} @style={{hash x=x}} />
        </motion.div>
      </template>,
    );
    assert.strictEqual(await promise, 50);
  });

  test('child animates to set variant even if variants are not found on parent', async function (assert) {
    const childVariants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 50, transition: { type: false } },
    };
    const x = motionValue(0);
    const { promise, resolve } = deferred<number>();
    const onComplete = () => resolve(x.get());
    await render(
      <template>
        <motion.div @animate="visible" @onAnimationComplete={{onComplete}}>
          <motion.div @variants={{childVariants}} @style={{hash x=x}} />
        </motion.div>
      </template>,
    );
    assert.strictEqual(await promise, 50);
  });

  test('applies applyOnEnd if set on initial', async function (assert) {
    const variants: Variants = {
      visible: { background: '#f00', transitionEnd: { display: 'none' } },
    };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @variants={{variants}}
          @initial="visible"
        />
      </template>,
    );
    assert.strictEqual(byTestId('el').style.display, 'none');
  });

  test('applies applyOnEnd and end of animation', async function (assert) {
    const variants: Variants = {
      hidden: { background: '#00f' },
      visible: { background: '#f00', transitionEnd: { display: 'none' } },
    };
    const display = motionValue('block');
    const { promise, resolve } = deferred<string>();
    const onComplete = () => frame.postRender(() => resolve(display.get()));
    await render(
      <template>
        <motion.div
          @initial="hidden"
          @animate="visible"
          @variants={{variants}}
          @transition={{hash type=false}}
          @onAnimationComplete={{onComplete}}
          @style={{hash display=display}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 'none');
  });

  test('accepts custom transition', async function (assert) {
    const variants: Variants = {
      hidden: { background: '#00f' },
      visible: {
        background: '#f00',
        transition: { from: '#555', ease: () => 0.5 },
      },
    };
    const background = motionValue('#00f');
    const { promise, resolve } = deferred<string>();
    const onUpdate = () => resolve(background.get());
    await render(
      <template>
        <motion.div
          @initial="hidden"
          @animate="visible"
          @variants={{variants}}
          @transition={{hash type=false}}
          @onUpdate={{onUpdate}}
          @style={{hash background=background}}
        />
      </template>,
    );
    assert.strictEqual(await promise, 'rgba(190, 60, 60, 1)');
  });

  test('respects orchestration props in transition prop', async function (assert) {
    const opacity = motionValue(0);
    const variants = { visible: { opacity: 1 }, hidden: { opacity: 0 } };
    const childVariants = { visible: { opacity: 0.9 }, hidden: { opacity: 0 } };
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial="hidden"
          @animate="visible"
          @transition={{hash type=false delayChildren=1}}
        >
          <motion.div
            data-testid="test"
            @variants={{childVariants}}
            @transition={{hash type=false}}
            @style={{hash opacity=opacity}}
          />
        </motion.div>
      </template>,
    );
    await new Promise((r) => requestAnimationFrame(r));
    assert.strictEqual(opacityOf(byTestId('test')), '0');
  });

  test('delay propagates throughout children', async function (assert) {
    const opacity = motionValue(0);
    const variants: Variants = {
      visible: { opacity: 1 },
      hidden: { opacity: 0 },
    };
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial="hidden"
          @animate="visible"
          @transition={{hash type=false delayChildren=1}}
        >
          <motion.div @variants={{variants}} @transition={{hash type=false}}>
            <motion.div
              @variants={{variants}}
              @style={{hash opacity=opacity}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await wait(300);
    assert.strictEqual(opacity.get(), 0);
  });

  test('propagates through components with no `animate` prop', async function (assert) {
    const opacity = motionValue(0);
    const variants: Variants = { visible: { opacity: 1 } };
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial="hidden"
          @animate="visible"
          @transition={{hash type=false}}
        >
          <motion.div>
            <motion.div
              @variants={{variants}}
              @transition={{hash type=false}}
              @style={{hash opacity=opacity}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await new Promise((r) => requestAnimationFrame(r));
    assert.strictEqual(opacity.get(), 1);
  });

  test("doesn't propagate to a component with its own `animate` prop", async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const opacity = motionValue(1);
    const parentVariants = { initial: { x: 0 }, animate: { x: 100 } };
    const childVariants = { initial: { opacity: 0 }, animate: { opacity: 1 } };
    await render(
      <template>
        <motion.div
          @initial="initial"
          @animate="animate"
          @variants={{parentVariants}}
          @transition={{hash duration=0.05}}
        >
          <motion.div
            @animate="initial"
            @variants={{childVariants}}
            @style={{hash opacity=opacity}}
            @transition={{hash duration=0.05}}
          />
        </motion.div>
      </template>,
    );
    await stepFrames(100);
    assert.strictEqual(opacity.get(), 0);
  });

  test('when: beforeChildren works correctly', async function (assert) {
    const opacity = motionValue(0.1);
    const variants: Variants = {
      visible: {
        opacity: 1,
        transition: { duration: 1, when: 'beforeChildren' },
      },
    };
    // jsdom has no computed opacity, so the parent animates from 0 there.
    // In a browser it reads 1, so it's given a start for `when` to wait on.
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial="hidden"
          @animate="visible"
          @style={{hash opacity=0}}
        >
          <motion.div>
            <motion.div
              @variants={{variants}}
              @style={{hash opacity=opacity}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await wait(200);
    assert.strictEqual(opacity.get(), 0.1);
  });

  test('when: afterChildren works correctly', async function (assert) {
    const parentOpacity = motionValue(0.1);
    const childOpacity = motionValue(0.1);
    const variants: Variants = {
      hidden: { opacity: 0, display: 'block' },
      visible: { opacity: 1, transitionEnd: { display: 'none' } },
    };
    MotionGlobalConfig.useManualTiming = true;
    const atComplete: number[][] = [];
    const recordComplete = () =>
      atComplete.push([parentOpacity.get(), childOpacity.get()]);
    const p = trackedObject<any>({ animate: 'hidden', onComplete: undefined });

    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @initial={{false}}
          @transition={{hash duration=0.1 when="afterChildren"}}
          @animate={{p.animate}}
          @style={{hash opacity=parentOpacity}}
          @onAnimationComplete={{p.onComplete}}
        >
          <motion.div>
            <motion.div
              @variants={{variants}}
              @transition={{hash duration=0.1}}
              @style={{hash opacity=childOpacity}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    p.animate = 'visible';
    p.onComplete = recordComplete;
    await settled();

    await stepFrames(50);
    assert.strictEqual(parentOpacity.get(), 0);
    assert.notStrictEqual(childOpacity.get(), 0);

    await stepFrames(500);
    assert.deepEqual(atComplete, [[1, 1]]);

    p.animate = 'hidden';
    await settled();

    await stepFrames(50);
    assert.strictEqual(parentOpacity.get(), 1);
    assert.notStrictEqual(childOpacity.get(), 1);

    await stepFrames(500);
    assert.deepEqual(atComplete, [
      [1, 1],
      [0, 0],
    ]);
  });

  /**
   * This test enshrines the behaviour that when a value is removed from an
   * element as the result of a parent variant, it should fallback to the
   * style prop. (A Motion bug kept for compatibility with Framer.)
   */
  test('FRAMER BUG: When a value is removed from an element as the result of a parent variant, fallback to style', async function (assert) {
    const p = trackedObject<any>({ animate: undefined });
    const variants = { a: { opacity: 0.5 }, b: { opacity: 1 }, c: {} };
    await render(
      <template>
        <motion.div @initial="a" @animate={{p.animate}}>
          <motion.div
            data-testid="child"
            @variants={{variants}}
            @transition={{hash type=false}}
            @style={{hash opacity=0}}
          />
        </motion.div>
      </template>,
    );
    const element = byTestId('child');
    assert.strictEqual(opacityOf(element), '0.5', 'mount');

    p.animate = 'a';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0.5', 'a');

    p.animate = 'b';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');

    p.animate = 'c';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0'); // Contained in variant a, which is set as initial
  });

  test('initial: false correctly propagates', async function (assert) {
    const opacity = motionValue(0.5);
    const variants = { visible: { opacity: 0.9 }, hidden: { opacity: 0 } };
    await render(
      <template>
        <motion.div @initial={{false}} @animate="visible">
          <motion.div>
            <motion.div
              @variants={{variants}}
              @style={{hash opacity=opacity}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await wait(200);
    assert.strictEqual(opacity.get(), 0.9);
  });

  test("initial=false doesn't propagate to props", async function (assert) {
    await render(
      <template>
        <motion.div @initial={{false}} @animate="test">
          <motion.div data-testid="child" @animate={{hash opacity=0.4}} />
        </motion.div>
      </template>,
    );
    assert.notStrictEqual(byTestId('child').style.opacity, '0.4');
  });

  test('nested controlled variants switch correctly', async function (assert) {
    const parentOpacity = motionValue(0.2);
    const childOpacity = motionValue(0.1);
    const p = trackedObject({ isOpen: false });
    const label = () => (p.isOpen ? 'visible' : 'hidden');
    const parentVariants = {
      visible: { opacity: 0.3 },
      hidden: { opacity: 0.4 },
    };
    const childVariants = {
      visible: { opacity: 0.5 },
      hidden: { opacity: 0.6 },
    };
    await render(
      <template>
        <motion.div
          @variants={{parentVariants}}
          @initial="hidden"
          @animate={{(label)}}
          @transition={{hash type=false}}
          @style={{hash opacity=parentOpacity}}
        >
          <motion.div
            @variants={{childVariants}}
            @initial="hidden"
            @transition={{hash type=false}}
            @animate={{(label)}}
            @style={{hash opacity=childOpacity}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(parentOpacity.get(), 0.4);
    assert.strictEqual(childOpacity.get(), 0.6);

    p.isOpen = true;
    await settled();
    await nextFrame();
    assert.deepEqual([parentOpacity.get(), childOpacity.get()], [0.3, 0.5]);
  });

  const staggerCases = [
    [
      'delayChildren: stagger()',
      { delayChildren: stagger(0.15) },
      { duration: 0.1 },
    ],
    [
      'delayChildren: stagger() with value-specific transitions',
      { delayChildren: stagger(0.15) },
      { opacity: { duration: 0.1 } },
    ],
    [
      'staggerChildren (deprecated)',
      { staggerChildren: 0.15 },
      { duration: 0.1 },
    ],
    [
      'staggerChildren (deprecated) with value-specific transitions',
      { staggerChildren: 0.15 },
      { opacity: { duration: 0.1 } },
    ],
  ] as const;
  for (const [name, parentTransition, childTransition] of staggerCases) {
    test(`Child variants correctly calculate delay based on ${name}`, async function (assert) {
      MotionGlobalConfig.useManualTiming = true;
      const a = motionValue(0);
      const b = motionValue(0);
      let isCorrectlyStaggered: boolean | undefined;
      a.on('change', (latest) => {
        if (latest >= 1 && isCorrectlyStaggered === undefined) {
          isCorrectlyStaggered = b.get() === 0;
        }
      });
      const parentVariants = {
        hidden: {},
        visible: { x: 100, transition: parentTransition },
      };
      const childVariants = {
        hidden: { opacity: 0 },
        visible: { opacity: 1, transition: childTransition },
      };
      await render(
        <template>
          <motion.div
            @variants={{parentVariants}}
            @initial="hidden"
            @animate="visible"
          >
            <motion.div @variants={{childVariants}} @style={{hash opacity=a}} />
            <motion.div @variants={{childVariants}} @style={{hash opacity=b}} />
          </motion.div>
        </template>,
      );
      await stepFrames(500);
      assert.true(isCorrectlyStaggered);
    });
  }

  test('components without variants are transparent to stagger order', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const order: number[] = [];
    const delayedBy: number[] = [];
    const staggerDuration = 0.1;
    const updateDelayedBy = (i: number) => {
      if (delayedBy[i] !== undefined) return;
      delayedBy[i] = frameData.timestamp;
    };
    const checkStaggerEquidistance = () => {
      let isEquidistant = true;
      for (let i = 1; i < delayedBy.length; i++) {
        const timeSincePrev = delayedBy[i - 1]! - delayedBy[i]!;
        if (Math.round(timeSincePrev / 100) * 100 !== staggerDuration * 1000) {
          isEquidistant = false;
        }
      }
      return isEquidistant;
    };
    const parentVariants: Variants = {
      visible: {
        transition: { staggerChildren: staggerDuration, staggerDirection: -1 },
      },
    };
    const variants: Variants = {
      hidden: { opacity: 0 },
      visible: { opacity: 1, transition: { duration: 0.000001 } },
    };
    const onAnimationComplete = spy();
    const update = (i: number) => () => {
      updateDelayedBy(i);
      order.push(i + 1);
    };
    const [u0, u1, u2, u3] = [update(0), update(1), update(2), update(3)];

    await render(
      <template>
        <motion.div
          @initial="hidden"
          @animate="visible"
          @variants={{parentVariants}}
          @onAnimationComplete={{onAnimationComplete}}
        >
          <motion.div>
            <motion.div />
            <motion.div
              @variants={{variants}}
              @onUpdate={{u0}}
              @style={{hash willChange="auto"}}
            />
            <motion.div
              @variants={{variants}}
              @onUpdate={{u1}}
              @style={{hash willChange="auto"}}
            />
          </motion.div>
          <motion.div>
            <motion.div
              @variants={{variants}}
              @onUpdate={{u2}}
              @style={{hash willChange="auto"}}
            />
            <motion.div
              @variants={{variants}}
              @onUpdate={{u3}}
              @style={{hash willChange="auto"}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await stepFrames(1000);

    assert.strictEqual(onAnimationComplete.calls.length, 1);
    assert.deepEqual(order, [4, 3, 2, 1]);
    assert.true(checkStaggerEquidistance());
  });

  test('onUpdate', async function (assert) {
    let latest = {};
    const { promise, resolve } = deferred();
    const onUpdate = (l: Record<string, unknown>) => (latest = l);
    const onComplete = () => frame.postRender(() => resolve(undefined));
    await render(
      <template>
        <motion.div
          @onUpdate={{onUpdate}}
          @initial={{hash x=0 y=0}}
          @animate={{hash x=100 y=100}}
          @transition={{hash duration=0.1}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    await promise;
    assert.deepEqual(latest, { x: 100, y: 100 });
  });

  test('onUpdate doesnt fire if no values have changed', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const onUpdate = spy<[Record<string, unknown>]>();
    const x = motionValue(0);
    const p = trackedObject({ xTarget: 0 });
    await render(
      <template>
        <motion.div
          @animate={{hash x=p.xTarget}}
          @transition={{hash type=false}}
          @onUpdate={{onUpdate}}
          @style={{hash x=x willChange="transform"}}
        />
      </template>,
    );
    await stepFrames(30);
    p.xTarget = 1;
    await settled();
    await stepFrames(30);
    p.xTarget = 1;
    await settled();
    await stepFrames(30);

    assert.strictEqual(onUpdate.calls.length, 1);
    assert.notStrictEqual(onUpdate.calls[0]![0].willChange, 'auto');
  });

  test('new child items animate from initial to animate', async function (assert) {
    const x = motionValue(0);
    const variants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 100, transition: { type: false } },
    };
    const p = trackedObject({ items: [0] });
    const xFor = (i: number) => (i === 1 ? x : 0);
    await render(
      <template>
        <motion.div @initial="hidden" @animate="visible">
          <motion.div>
            {{#each p.items as |i|}}
              <motion.div @variants={{variants}} @style={{hash x=(xFor i)}} />
            {{/each}}
          </motion.div>
        </motion.div>
      </template>,
    );
    p.items = [0, 1];
    await settled();
    await nextFrame();
    assert.strictEqual(x.get(), 100);
  });

  test('style is used as fallback when a variant is removed from animate', async function (assert) {
    const p = trackedObject<any>({ animate: undefined });
    const variants = { a: { opacity: 1 } };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=0}}
        />
      </template>,
    );
    const element = byTestId('el');
    assert.strictEqual(opacityOf(element), '0');

    p.animate = 'a';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');

    p.animate = undefined;
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0');
  });

  test('style is active once value has been removed from animate', async function (assert) {
    const p = trackedObject<any>({ animate: undefined, opacity: 0 });
    const variants = { a: { opacity: 1, rotate: 1 } };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=p.opacity rotate=p.opacity}}
        />
      </template>,
    );
    const element = byTestId('el');
    assert.strictEqual(opacityOf(element), '0');
    assert.strictEqual(transformOf(element), 'none');

    p.animate = 'a';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');
    assert.strictEqual(transformOf(element), 'rotate(1deg)');

    p.animate = undefined;
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0');
    assert.strictEqual(transformOf(element), 'none');

    p.opacity = 0.5;
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0.5');
    assert.strictEqual(transformOf(element), 'rotate(0.5deg)');

    // Re-adding value to animated stack will animate value correctly
    p.animate = 'a';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');
    assert.strictEqual(transformOf(element), 'rotate(1deg)');

    // While animate is active, changing style doesn't change value
    p.opacity = 0.75;
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');
    assert.strictEqual(transformOf(element), 'rotate(1deg)');
  });

  test('variants work the same whether defined inline or not', async function (assert) {
    const variants = { foo: { opacity: [1, 0, 1] } };
    const outputA: number[] = [];
    const outputB: number[] = [];
    const p = trackedObject({ activeVariants: ['foo'] });
    const onUpdateA = ({ opacity }: { opacity: number }) =>
      outputA.push(opacity);
    const onUpdateB = ({ opacity }: { opacity: number }) =>
      outputB.push(opacity);
    await render(
      <template>
        <motion.div
          class="box bg-blue"
          @animate={{p.activeVariants}}
          @variants={{hash foo=(hash opacity=(array 1 0 1))}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdateA}}
        />
        <motion.div
          class="box bg-green"
          @animate={{p.activeVariants}}
          @variants={{variants}}
          @transition={{hash duration=0.1}}
          @onUpdate={{onUpdateB}}
        />
      </template>,
    );
    await wait(100);
    p.activeVariants = ['foo', 'bar'];
    await settled();
    await wait(100);
    assert.strictEqual(outputA.length, outputB.length);
  });

  test('style is used as fallback when a variant changes to not contain that style', async function (assert) {
    const p = trackedObject<any>({ animate: undefined });
    const variants = { a: { opacity: 1 }, b: { x: 100 } };
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{p.animate}}
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=0}}
        />
      </template>,
    );
    const element = byTestId('el');
    assert.strictEqual(opacityOf(element), '0');

    p.animate = 'a';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '1');

    p.animate = 'b';
    await settled();
    await nextFrame();
    assert.strictEqual(opacityOf(element), '0');
  });

  test('Children correctly animate to removed values even when not rendering along with parents', async function (assert) {
    // The child's args never change, so like React.memo it doesn't re-render
    const p = trackedObject({ isVisible: false });
    const label = () => (p.isVisible ? 'visible' : 'hidden');
    const childVariants = {
      visible: { x: 100, opacity: 1 },
      hidden: { opacity: 0 },
    };
    await render(
      <template>
        <motion.div @initial={{hash x=0}} @animate={{(label)}}>
          <motion.div
            data-testid="child"
            @variants={{childVariants}}
            @transition={{hash type=false}}
          />
        </motion.div>
      </template>,
    );
    const element = byTestId('child');

    p.isVisible = true;
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(element), 'translateX(100px)');

    p.isVisible = false;
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(element), 'none');
  });

  test("Protected keys don't persist after setActive fires", async function (assert) {
    const s = trackedObject({ isHover: false, isPressed: false, variant: 'a' });
    const variants = () =>
      s.isHover ? [s.variant, `${s.variant}-hover`] : [s.variant];
    const hoverStart = () => (s.isHover = true);
    const hoverEnd = () => (s.isHover = false);
    const tapStart = () => (s.isPressed = true);
    const tapEnd = () => (s.isPressed = false);
    const setB = () => (s.variant = 'b');
    const triggerVariants = { b: { backgroundColor: 'rgb(0,255,255)' } };
    const innerVariants = {
      // This state lingers too long.
      'a-hover': { backgroundColor: 'rgb(150,150,0)' },
      b: { backgroundColor: 'rgb(0,255,255)' },
      'b-hover': { backgroundColor: 'rgb(0, 150,150)' },
    };
    await render(
      <template>
        <MotionConfig @transition={{hash type=false}}>
          <motion.div
            data-testid="parent"
            @animate={{(variants)}}
            @onHoverStart={{hoverStart}}
            @onHoverEnd={{hoverEnd}}
            @onTapStart={{tapStart}}
            @onTap={{tapEnd}}
            @onTapCancel={{tapEnd}}
          >
            <motion.div
              data-testid="variant-trigger"
              @onTap={{setB}}
              @style={{hash
                width=300
                height=300
                backgroundColor="rgb(255,255,0)"
              }}
              @variants={{triggerVariants}}
            >
              <motion.div
                data-testid="inner"
                @style={{hash
                  width=100
                  height=100
                  backgroundColor="rgb(255,255,0)"
                }}
                @variants={{innerVariants}}
              />
            </motion.div>
          </motion.div>
        </MotionConfig>
      </template>,
    );
    const inner = byTestId('inner');
    const bg = () => getComputedStyle(inner).backgroundColor;
    assert.strictEqual(bg(), 'rgb(255, 255, 0)');

    await pointerEnter(byTestId('parent'));
    await nextFrame();
    await nextFrame();
    await nextFrame();
    await settled();
    assert.strictEqual(bg(), 'rgb(150, 150, 0)');

    await pointerDown(byTestId('variant-trigger'));
    await pointerUp(byTestId('variant-trigger'));
    await nextFrame();
    await nextFrame();
    await nextFrame();
    await settled();
    await nextFrame();
    assert.strictEqual(bg(), 'rgb(0, 150, 150)');
  });

  test('child onAnimationStart triggers from parent animations', async function (assert) {
    const variants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 100, transition: { type: false } },
    };
    const childVariants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 50, transition: { type: false } },
    };
    const { promise, resolve } = deferred<string>();
    await render(
      <template>
        <motion.div @animate="visible" @variants={{variants}}>
          <motion.div
            @variants={{childVariants}}
            @onAnimationStart={{resolve}}
          />
        </motion.div>
      </template>,
    );
    assert.strictEqual(await promise, 'visible');
  });

  test('child onAnimationComplete triggers from parent animations', async function (assert) {
    const variants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 100, transition: { type: false } },
    };
    const childVariants: Variants = {
      hidden: { opacity: 0, x: -100, transition: { type: false } },
      visible: { opacity: 1, x: 50, transition: { type: false } },
    };
    const { promise, resolve } = deferred<string>();
    await render(
      <template>
        <motion.div @animate="visible" @variants={{variants}}>
          <motion.div
            @variants={{childVariants}}
            @onAnimationComplete={{resolve}}
          />
        </motion.div>
      </template>,
    );
    assert.strictEqual(await promise, 'visible');
  });

  test('changing values within an inherited variant triggers an animation', async function (assert) {
    const p = trackedObject({ x: 0 });
    await render(
      <template>
        <motion.div @initial={{false}} @animate="variant">
          <motion.div
            data-testid="element"
            @variants={{hash variant=(hash x=p.x)}}
            @transition={{hash type=false}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    const element = byTestId('element');
    assert.strictEqual(transformOf(element), 'none');

    p.x = 100;
    await settled();
    await nextFrame();
    assert.strictEqual(transformOf(element), 'translateX(100px)');
  });

  test('transitionEnd from instant animation does not override subsequent variant', async function (assert) {
    // https://github.com/motiondivision/motion/issues/1668
    const p = trackedObject({ variant: 'off' });
    const variants = {
      on: {
        opacity: 1,
        transition: { type: false },
        transitionEnd: { display: 'flex' },
      },
      off: { opacity: 0.5, display: 'none', transition: { type: false } },
    };
    await render(
      <template>
        <motion.div
          data-testid="target"
          @animate={{p.variant}}
          @initial="off"
          @variants={{variants}}
          @style={{hash display="none"}}
        />
      </template>,
    );
    const element = byTestId('target');
    await nextFrame();

    // Switch to "on" - with type:false, the animation completes instantly
    // but onComplete is deferred to frame.update
    p.variant = 'on';
    await settled();

    // Switch to "off" BEFORE the frame fires
    p.variant = 'off';
    await settled();

    await nextFrame();
    await nextFrame();
    assert.strictEqual(element.style.display, 'none');
  });

  test('staggerChildren is calculated correctly for new children', async function (assert) {
    MotionGlobalConfig.useManualTiming = true;
    const frameDuration = 1000 / 60;
    const p = trackedObject({ items: ['1', '2'] });
    const variants = { enter: { transition: { delayChildren: stagger(0.1) } } };
    const childVariants = { enter: { opacity: 1 } };
    await render(
      <template>
        <motion.div @animate="enter" @variants={{variants}}>
          {{#each p.items key="@identity" as |item|}}
            <motion.div
              id={{item}}
              class="item"
              @variants={{childVariants}}
              @initial={{hash opacity=0}}
            />
          {{/each}}
        </motion.div>
      </template>,
    );
    await stepFrames(4 * frameDuration);

    p.items = ['1', '2', '3', '4', '5'];
    await settled();

    await stepFrames(10 * frameDuration);

    const opacities = Array.from(document.querySelectorAll('.item')).map((el) =>
      parseFloat(getComputedStyle(el).opacity),
    );
    // All opacities should be unique
    assert.strictEqual(
      new Set(opacities).size,
      opacities.length,
      JSON.stringify(opacities),
    );
  });
});

module(
  'ported(react) | motion | Variant propagation to later-mounted children',
  function (hooks) {
    setupRenderingTest(hooks);

    // framer-motion mounts these children with a Suspense boundary; in Ember
    // the closest equivalent is a child rendered later with `{{#if}}`.
    test('child mounted later should animate from initial variant when parent is already animating', async function (assert) {
      const childOpacity = motionValue(0);
      const onAnimationStart = spy();
      const p = trackedObject({ showChild: false });
      const variants = {
        hidden: { opacity: 0 },
        visible: { opacity: 1, transition: { type: false } },
      };
      await render(
        <template>
          <motion.div
            @initial="hidden"
            @animate="visible"
            @variants={{variants}}
          >
            {{#if p.showChild}}
              <motion.div
                @variants={{variants}}
                @style={{hash opacity=childOpacity}}
                @onAnimationStart={{onAnimationStart}}
              />
            {{/if}}
          </motion.div>
        </template>,
      );
      await nextFrame();
      p.showChild = true;
      await settled();
      await nextFrame();
      await nextFrame();
      assert.ok(onAnimationStart.calls.length > 0);
      assert.strictEqual(childOpacity.get(), 1);
    });

    test('child mounted later should not skip directly to animate variant values', async function (assert) {
      const childOpacity = motionValue(1);
      const p = trackedObject({ showChild: false });
      const variants = {
        hidden: { opacity: 0 },
        visible: { opacity: 1, transition: { duration: 10 } },
      };
      await render(
        <template>
          <motion.div
            @initial="hidden"
            @animate="visible"
            @variants={{variants}}
          >
            {{#if p.showChild}}
              <motion.div
                @variants={{variants}}
                @style={{hash opacity=childOpacity}}
              />
            {{/if}}
          </motion.div>
        </template>,
      );
      await nextFrame();
      p.showChild = true;
      await settled();
      await nextFrame();
      // One frame into a 10-second animation: near 0, not 1
      assert.ok(childOpacity.get() < 0.5, String(childOpacity.get()));
    });

    test('child mounted later should re-animate after animationState reset', async function (assert) {
      const childOpacity = motionValue(0);
      const p = trackedObject({ showChild: false });
      const variants = {
        hidden: { opacity: 0 },
        visible: { opacity: 1, transition: { type: false } },
      };
      await render(
        <template>
          <motion.div
            @initial="hidden"
            @animate="visible"
            @variants={{variants}}
          >
            {{#if p.showChild}}
              <motion.div
                id="reset-test-child"
                @variants={{variants}}
                @style={{hash opacity=childOpacity}}
              />
            {{/if}}
          </motion.div>
        </template>,
      );
      await nextFrame();
      p.showChild = true;
      await settled();
      await nextFrame();
      await nextFrame();
      assert.strictEqual(childOpacity.get(), 1);

      const ve = visualElementStore.get(
        document.querySelector('#reset-test-child')!,
      );
      assert.ok(ve?.animationState);
      ve!.animationState!.reset();
      childOpacity.set(0);
      ve!.animationState!.animateChanges();
      await nextFrame();
      await nextFrame();
      assert.strictEqual(childOpacity.get(), 1);
    });
  },
);

module('ported(react) | motion | inherit={false}', function (hooks) {
  setupRenderingTest(hooks);

  test('child does not follow parent variant changes', async function (assert) {
    const p = trackedObject({ variant: 'a' });
    const variants = { a: { opacity: 0.2 }, b: { opacity: 0.8 } };
    await render(
      <template>
        <motion.div @animate={{p.variant}} @initial="a">
          <motion.div
            data-testid="child"
            @inherit={{false}}
            @variants={{variants}}
            @transition={{hash type=false}}
            @style={{hash opacity=0.5}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(byTestId('child').style.opacity, '0.5');

    p.variant = 'b';
    await settled();
    await nextFrame();
    await nextFrame();
    assert.strictEqual(byTestId('child').style.opacity, '0.5');
  });

  test('descendants of an inherit={false} node do not follow the outer parent', async function (assert) {
    const p = trackedObject({ variant: 'a' });
    const variants = { a: { opacity: 0.2 }, b: { opacity: 0.8 } };
    const empty = {};
    await render(
      <template>
        <motion.div @animate={{p.variant}} @initial="a">
          <motion.div @inherit={{false}} @variants={{empty}}>
            <motion.div
              data-testid="grandchild"
              @variants={{variants}}
              @transition={{hash type=false}}
              @style={{hash opacity=0.5}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(byTestId('grandchild').style.opacity, '0.5');

    p.variant = 'b';
    await settled();
    await nextFrame();
    await nextFrame();
    assert.strictEqual(byTestId('grandchild').style.opacity, '0.5');
  });

  test('descendants of a plain inherit={false} node do not follow the outer parent', async function (assert) {
    const p = trackedObject({ variant: 'a' });
    const variants = { a: { opacity: 0.2 }, b: { opacity: 0.8 } };
    await render(
      <template>
        <motion.div @animate={{p.variant}} @initial="a">
          <motion.div @inherit={{false}}>
            <motion.div
              data-testid="grandchild"
              @variants={{variants}}
              @transition={{hash type=false}}
              @style={{hash opacity=0.5}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(byTestId('grandchild').style.opacity, '0.5');

    p.variant = 'b';
    await settled();
    await nextFrame();
    await nextFrame();
    assert.strictEqual(byTestId('grandchild').style.opacity, '0.5');
  });

  test('child does not follow parent gesture variants', async function (assert) {
    const variants = { rest: { opacity: 0.2 }, hover: { opacity: 0.8 } };
    await render(
      <template>
        <motion.div data-testid="parent" @animate="rest" @whileHover="hover">
          <motion.div
            data-testid="child"
            @inherit={{false}}
            @variants={{variants}}
            @transition={{hash type=false}}
            @style={{hash opacity=0.5}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    await pointerEnter(byTestId('parent'));
    await nextFrame();
    await nextFrame();
    assert.strictEqual(byTestId('child').style.opacity, '0.5');
  });
});

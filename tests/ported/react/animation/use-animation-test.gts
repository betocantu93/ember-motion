/**
 * Ported from framer-motion
 * packages/framer-motion/src/animation/__tests__/index.test.tsx (MIT).
 *
 * `useAnimation()` maps to `useAnimationControls(owner)`; React's
 * `useEffect` maps to code run after `render()`.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import {
  motion,
  useAnimation,
  useAnimationControls,
  useMotionValue,
} from 'ember-motion';
import { byTestId, deferred } from '../motion/-utils.ts';

module('ported(react) | animation | useAnimation', function (hooks) {
  setupRenderingTest(hooks);

  test('animates on mount', async function (assert) {
    const animation = useAnimation(this.owner);
    const x = useMotionValue(0);
    await render(
      <template>
        <motion.div @animate={{animation}} @style={{hash x=x}} />
      </template>,
    );
    await animation.start({ x: 100 });
    assert.strictEqual(x.get(), 100);
  });

  test("fires a component's onAnimationComplete", async function (assert) {
    const animation = useAnimationControls(this.owner);
    const x = useMotionValue(0);
    const { promise, resolve } = deferred<number>();
    const onComplete = () => resolve(x.get());
    await render(
      <template>
        <motion.div
          @animate={{animation}}
          @style={{hash x=x}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    void animation.start({ x: 100 });
    assert.strictEqual(await promise, 100);
  });

  test("fires a component's onAnimationComplete with the animation definition", async function (assert) {
    const animation = useAnimationControls(this.owner);
    const x = useMotionValue(0);
    const { promise, resolve } = deferred<unknown>();
    await render(
      <template>
        <motion.div
          @animate={{animation}}
          @style={{hash x=x}}
          @onAnimationComplete={{resolve}}
        />
      </template>,
    );
    void animation.start({ x: 100 });
    assert.deepEqual(await promise, { x: 100 });
  });

  test("variants fire a child's onAnimationComplete", async function (assert) {
    const variants = { hidden: { opacity: 0 }, visible: { opacity: 1 } };
    const { promise, resolve } = deferred<unknown>();
    await render(
      <template>
        <motion.div
          @initial="hidden"
          @animate="visible"
          @variants={{variants}}
          @transition={{hash type=false}}
        >
          <motion.div
            @onAnimationComplete={{resolve}}
            @transition={{hash type=false}}
            @variants={{variants}}
          />
        </motion.div>
      </template>,
    );
    assert.strictEqual(await promise, 'visible');
  });

  test('animates to named variants', async function (assert) {
    const animation = useAnimationControls(this.owner);
    const variants = { foo: { x: 100 } };
    const x = useMotionValue(0);
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @animate={{animation}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await animation.start('foo');
    assert.strictEqual(x.get(), 100);
  });

  test('animates to named variants via variants prop', async function (assert) {
    const animation = useAnimationControls(this.owner);
    const variants = { foo: { x: 200 } };
    const x = useMotionValue(0);
    await render(
      <template>
        <motion.div
          @variants={{variants}}
          @animate={{animation}}
          @style={{hash x=x}}
        />
      </template>,
    );
    await animation.start('foo');
    assert.strictEqual(x.get(), 200);
  });

  test('propagates variants to children', async function (assert) {
    const controls = useAnimationControls(this.owner);
    const variants = { foo: { x: 100 } };
    const childVariants = { foo: { backgroundColor: '#fff' } };
    const x = useMotionValue(0);
    const backgroundColor = useMotionValue('#000');
    await render(
      <template>
        <motion.div
          @animate={{controls}}
          @variants={{variants}}
          @style={{hash x=x}}
        >
          <motion.div
            @variants={{childVariants}}
            @style={{hash backgroundColor=backgroundColor}}
          />
        </motion.div>
      </template>,
    );
    await controls.start('foo');
    assert.deepEqual([x.get(), backgroundColor.get()], [100, '#fff']);
  });

  test('respects initial even if passed controls', async function (assert) {
    const controls = useAnimationControls(this.owner);
    await render(
      <template>
        <motion.div
          data-testid="el"
          @animate={{controls}}
          @initial={{hash x=10 background="#fff"}}
        />
      </template>,
    );
    const element = byTestId('el');
    assert.strictEqual(element.style.transform, 'translateX(10px)');
    assert.strictEqual(
      getComputedStyle(element).backgroundColor,
      'rgb(255, 255, 255)',
    );
  });

  test('propagates variants to children even if not variants set on controlling component', async function (assert) {
    const controls = useAnimationControls(this.owner);
    const childVariants = { foo: { backgroundColor: '#fff' } };
    const backgroundColor = useMotionValue('#000');
    await render(
      <template>
        <motion.div @animate={{controls}}>
          <motion.div
            @variants={{childVariants}}
            @style={{hash backgroundColor=backgroundColor}}
          />
        </motion.div>
      </template>,
    );
    await controls.start('foo');
    assert.strictEqual(backgroundColor.get(), '#fff');
  });

  test('accepts array of variants', async function (assert) {
    const animation = useAnimationControls(this.owner);
    await render(<template><motion.div @animate={{animation}} /></template>);
    void animation.start(['a', 'b']);
    assert.ok(true);
  });

  test('.set sets values of bound components', async function (assert) {
    const xa = useMotionValue(0);
    const xb = useMotionValue(0);
    const controls = useAnimationControls(this.owner);
    await render(
      <template>
        <motion.div @animate={{controls}} @style={{hash x=xa}} />
        <motion.div @animate={{controls}} @style={{hash x=xb}} />
      </template>,
    );
    controls.set({ x: 1 });
    assert.deepEqual([xa.get(), xb.get()], [1, 1]);
  });

  test('.set accepts state depending on custom attribute', async function (assert) {
    const xa = useMotionValue(0);
    const xb = useMotionValue(0);
    const controls = useAnimationControls(this.owner);
    await render(
      <template>
        <motion.div @animate={{controls}} @custom={{1}} @style={{hash x=xa}} />
        <motion.div @animate={{controls}} @custom={{2}} @style={{hash x=xb}} />
      </template>,
    );
    controls.set((custom: number) => ({ x: 1 * custom }));
    assert.deepEqual([xa.get(), xb.get()], [1, 2]);
  });

  test('.start accepts state depending on custom attribute', async function (assert) {
    const xa = useMotionValue(0);
    const xb = useMotionValue(0);
    const controls = useAnimationControls(this.owner);
    await render(
      <template>
        <motion.div @animate={{controls}} @custom={{1}} @style={{hash x=xa}} />
        <motion.div @animate={{controls}} @custom={{2}} @style={{hash x=xb}} />
      </template>,
    );
    await controls.start((custom: number) => ({ x: 1 * custom }));
    assert.deepEqual([xa.get(), xb.get()], [1, 2]);
  });

  test('pathOffset is accepted', async function (assert) {
    const controls = useAnimationControls(this.owner);
    await render(<template><motion.div @animate={{controls}} /></template>);
    void controls.start({ pathOffset: 1 });
    assert.ok(true);
  });

  test('.set updates variants throughout a tree', async function (assert) {
    const xa = useMotionValue(0);
    const xb = useMotionValue(0);
    const controls = useAnimationControls(this.owner);
    const parent = { foo: { x: 1 } };
    const child = { foo: { x: 2 } };
    await render(
      <template>
        <motion.div
          @animate={{controls}}
          @variants={{parent}}
          @style={{hash x=xa}}
        >
          <motion.div @variants={{child}} @style={{hash x=xb}} />
        </motion.div>
      </template>,
    );
    controls.set('foo');
    assert.deepEqual([xa.get(), xb.get()], [1, 2]);
  });
});

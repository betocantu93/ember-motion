/* eslint-disable @typescript-eslint/no-explicit-any, @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-member-access -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/rerender-unchanged-props.test.tsx (MIT).
 *
 * A parent re-rendering a motion element with args equal to the last
 * render's (recomputed `(hash)`es included) has nothing to update, so the
 * element skips its prop update, feature update, animation diff and render.
 * In Ember, a "re-render" is a tracked value an arg depends on being set
 * again, which recomputes the arg.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import {
  AnimatePresence,
  motion,
  motionValue,
  useTransform,
} from 'ember-motion';
import { visualElementStore, type VisualElement } from 'motion-dom';
import { byTestId, nextFrame } from './-utils.ts';

/** Count calls to a method of an object, standing in for `jest.spyOn`. */
function spyOn<T extends object>(object: T, method: keyof T) {
  const original = object[method] as unknown as (...args: unknown[]) => unknown;
  const calls: unknown[][] = [];
  (object as Record<keyof T, unknown>)[method] = function (
    this: unknown,
    ...args: unknown[]
  ) {
    calls.push(args);
    return original.apply(this, args);
  };
  return calls;
}

const veOf = (id: string) =>
  visualElementStore.get(byTestId(id)) as VisualElement;

module(
  'ported(react) | motion | re-rendering with unchanged props',
  function (hooks) {
    setupRenderingTest(hooks);

    test("skips the element's update, features and animations", async function (assert) {
      // Every arg depends on `p.renders`, so each is recomputed when it's set
      const p = trackedObject({ renders: 0 });
      const same = <T,>(value: T, renders: number) => (void renders, value);
      await render(
        <template>
          <motion.div
            data-testid="el"
            @initial={{hash opacity=(same 0 p.renders)}}
            @animate={{hash opacity=(same 1 p.renders)}}
            @style={{hash
              x=(same 10 p.renders)
              backgroundColor=(same "red" p.renders)
            }}
            @transition={{hash duration=0.01}}
          />
        </template>,
      );
      await nextFrame();

      const ve = veOf('el');
      const update = spyOn(ve, 'update');
      const updateFeatures = spyOn(ve, 'updateFeatures');
      const render_ = spyOn(ve, 'render');
      const animateChanges = spyOn(ve.animationState!, 'animateChanges');

      // Recompute the args with the same values
      p.renders++;
      await settled();
      await nextFrame();

      assert.strictEqual(update.length, 0);
      assert.strictEqual(updateFeatures.length, 0);
      assert.strictEqual(render_.length, 0);
      assert.strictEqual(animateChanges.length, 0);
    });

    test('still updates when a prop changes', async function (assert) {
      const p = trackedObject({ opacity: 1 });
      await render(
        <template>
          <motion.div
            data-testid="el"
            @animate={{hash opacity=p.opacity}}
            @transition={{hash type=false}}
            @style={{hash backgroundColor="red"}}
          />
        </template>,
      );
      await nextFrame();
      assert.strictEqual(byTestId('el').style.opacity, '1');

      p.opacity = 0.5;
      await settled();
      await nextFrame();
      assert.strictEqual(byTestId('el').style.opacity, '0.5');
    });

    test('still updates when a nested value changes', async function (assert) {
      const p = trackedObject({ color: 'red' });
      await render(
        <template>
          <motion.div
            data-testid="el"
            @style={{hash backgroundColor=p.color}}
          />
        </template>,
      );
      p.color = 'blue';
      await settled();
      await nextFrame();
      assert.strictEqual(byTestId('el').style.backgroundColor, 'blue');
    });

    test('picks up a new event handler', async function (assert) {
      const x = motionValue(0);
      let first = 0;
      let second = 0;
      const onFirst = () => first++;
      const onSecond = () => second++;
      const p = trackedObject<any>({ target: 10, onComplete: onFirst });
      await render(
        <template>
          <motion.div
            @animate={{hash x=p.target}}
            @style={{hash x=x}}
            @transition={{hash type=false}}
            @onAnimationComplete={{p.onComplete}}
          />
        </template>,
      );
      await nextFrame();
      assert.strictEqual(first, 1);

      p.target = 20;
      p.onComplete = onSecond;
      await settled();
      await nextFrame();
      assert.strictEqual(x.get(), 20);
      assert.strictEqual(first, 1);
      assert.strictEqual(second, 1);
    });

    test("still animates when only the parent's variant changes", async function (assert) {
      const p = trackedObject({ label: 'a' });
      const variants = { a: { opacity: 1 }, b: { opacity: 0.5 } };
      await render(
        <template>
          <motion.div @animate={{p.label}}>
            <motion.div
              data-testid="child"
              @variants={{variants}}
              @transition={{hash type=false}}
            />
          </motion.div>
        </template>,
      );
      await nextFrame();
      assert.strictEqual(byTestId('child').style.opacity, '1');

      p.label = 'b';
      await settled();
      await nextFrame();
      assert.strictEqual(byTestId('child').style.opacity, '0.5');
    });

    test('still exits when only presence changes', async function (assert) {
      const x = motionValue(0);
      const p = trackedObject({ isVisible: true });
      await render(
        <template>
          <AnimatePresence>
            {{#if p.isVisible}}
              <motion.div
                @exit={{hash x=100}}
                @style={{hash x=x}}
                @transition={{hash type=false}}
              />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      p.isVisible = false;
      await settled();
      await nextFrame();
      assert.strictEqual(x.get(), 100);
    });

    test('still writes values set during the parent render', async function (assert) {
      const source = motionValue(0.5);
      const p = trackedObject({ max: 1 });
      const opacityFor = (max: number) =>
        useTransform(source, [0, 1], [0, max]);
      await render(
        <template>
          <motion.div
            data-testid="el"
            @style={{hash opacity=(opacityFor p.max)}}
          />
        </template>,
      );
      await nextFrame();
      assert.strictEqual(byTestId('el').style.opacity, '0.5');

      p.max = 0.5;
      await settled();
      await nextFrame();
      assert.strictEqual(byTestId('el').style.opacity, '0.25');
    });

    test('layout components update with every parent render', async function (assert) {
      const p = trackedObject({ renders: 0 });
      const same = <T,>(value: T, renders: number) => (void renders, value);
      await render(
        <template>
          <motion.div
            data-testid="el"
            @layout={{true}}
            @style={{hash width=(same 100 p.renders)}}
          />
        </template>,
      );
      await nextFrame();
      const update = spyOn(veOf('el'), 'update');
      p.renders++;
      await settled();
      assert.ok(update.length > 0);
    });
  },
);

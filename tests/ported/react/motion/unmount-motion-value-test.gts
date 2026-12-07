/* eslint-disable @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-call, @typescript-eslint/no-unsafe-member-access -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/unmount-motion-value.test.tsx (MIT).
 *
 * Regression coverage for issue #3315: unmounting doesn't synchronously stop
 * animations on the motion values a VisualElement owns; a deferred
 * auto-stop runs instead when nothing resubscribes.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import { frame, motion } from 'ember-motion';
import { visualElementStore } from 'motion-dom';
import { byTestId, nextFrame } from './-utils.ts';

module(
  'ported(react) | motion | motion value lifecycle on unmount (#3315)',
  function (hooks) {
    setupRenderingTest(hooks);

    async function setup() {
      const p = trackedObject({ show: true });
      await render(
        <template>
          {{#if p.show}}
            <motion.div
              data-testid="el"
              @animate={{hash x=100}}
              @transition={{hash duration=10 ease="linear"}}
            />
          {{/if}}
        </template>,
      );
      await nextFrame();
      const ve = visualElementStore.get(byTestId('el'))!;
      const xValue = ve.getValue('x')!;
      const unmount = async () => {
        p.show = false;
        await settled();
      };
      return { ve, xValue, unmount };
    }

    test('does not synchronously stop animations on VE-owned motion values', async function (assert) {
      const { ve, xValue, unmount } = await setup();
      assert.strictEqual(xValue.owner, ve);
      assert.true(xValue.isAnimating());

      // Subscribe so the deferred auto-stop won't run when the VE unmounts
      const stopListening = xValue.on('change', () => {});
      await unmount();
      assert.true(xValue.isAnimating());
      stopListening();
    });

    test('deferred auto-stop fires on next frame when nothing resubscribes', async function (assert) {
      const { xValue, unmount } = await setup();
      assert.true(xValue.isAnimating());

      await unmount();
      // Synchronously, animation is still running...
      assert.true(xValue.isAnimating());

      // ...but with no listener attached, the deferred auto-stop runs on the
      // next frame and the animation is cleaned up.
      await nextFrame();
      assert.false(xValue.isAnimating());
    });

    test('animation can survive an unmount-then-resubscribe within a single frame', async function (assert) {
      const { xValue, unmount } = await setup();
      assert.true(xValue.isAnimating());

      await unmount();
      // Simulate a remount re-establishing a change listener before the
      // deferred auto-stop callback runs.
      const stopListening = xValue.on('change', () => {});
      await nextFrame();

      assert.true(xValue.isAnimating());
      const valueAfterRemount = xValue.get();
      await new Promise<void>((resolve) => frame.postRender(() => resolve()));
      assert.notStrictEqual(xValue.get(), valueAfterRemount);
      stopListening();
    });
  },
);

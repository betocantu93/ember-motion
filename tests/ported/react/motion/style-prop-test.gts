/* eslint-disable @typescript-eslint/no-explicit-any, @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-member-access -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/style-prop.test.tsx (MIT).
 *
 * ember-motion has no `isStatic` mode, so the first test runs without it.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import { motion, motionValue } from 'ember-motion';
import { byTestId, nextMicrotask } from './-utils.ts';

const transformOf = (element: Element) =>
  (element as HTMLElement).style.transform || 'none';

module('ported(react) | motion | style prop', function (hooks) {
  setupRenderingTest(hooks);

  test('should remove non-set styles', async function (assert) {
    const p = trackedObject<any>({ style: { position: 'absolute' } });
    await render(
      <template>
        <motion.div data-testid="child" @style={{p.style}} />
      </template>,
    );
    assert.strictEqual(
      getComputedStyle(byTestId('child')).position,
      'absolute',
    );

    p.style = {};
    await settled();
    assert.notStrictEqual(
      getComputedStyle(byTestId('child')).position,
      'absolute',
    );
  });

  test('should update transforms when passed a new value', async function (assert) {
    const p = trackedObject({ x: 0 });
    await render(
      <template>
        <motion.div data-testid="el" @style={{hash x=p.x}} />
      </template>,
    );
    assert.strictEqual(transformOf(byTestId('el')), 'none');

    p.x = 1;
    await settled();
    await nextMicrotask();
    assert.strictEqual(transformOf(byTestId('el')), 'translateX(1px)');

    p.x = 0;
    await settled();
    await nextMicrotask();
    assert.strictEqual(transformOf(byTestId('el')), 'none');
  });

  test("doesn't update transforms that are handled by animation props", async function (assert) {
    const p = trackedObject({ x: 0 });
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash x=1}}
          @animate={{hash x=200}}
          @style={{hash x=p.x}}
        />
      </template>,
    );
    assert.strictEqual(transformOf(byTestId('el')), 'translateX(1px)');

    p.x = 2;
    await settled();
    assert.notStrictEqual(transformOf(byTestId('el')), 'translateX(2px)');
  });

  test('should update when passed new MotionValue', async function (assert) {
    const x = motionValue(1);
    const y = motionValue(2);
    const z = motionValue(3);
    const p = trackedObject({ useX: false });
    const style = () => ({
      x: p.useX ? x : 0,
      y: !p.useX ? y : 0,
      z: !p.useX ? z : 0,
    });
    await render(
      <template><motion.div data-testid="el" @style={{(style)}} /></template>,
    );
    assert.strictEqual(
      transformOf(byTestId('el')),
      'translateY(2px) translateZ(3px)',
    );

    p.useX = true;
    await settled();
    await nextMicrotask();
    assert.strictEqual(transformOf(byTestId('el')), 'translateX(1px)');

    p.useX = false;
    await settled();
    await nextMicrotask();
    assert.strictEqual(
      transformOf(byTestId('el')),
      'translateY(2px) translateZ(3px)',
    );
  });

  test('should update when swapping between motion value and static value', async function (assert) {
    const backgroundColor = motionValue('#fff');
    const p = trackedObject({ useBackgroundColor: true });
    const style = () => ({
      backgroundColor: p.useBackgroundColor ? backgroundColor : '#000',
    });
    await render(
      <template><motion.div data-testid="el" @style={{(style)}} /></template>,
    );
    const bg = () => getComputedStyle(byTestId('el')).backgroundColor;
    assert.strictEqual(bg(), 'rgb(255, 255, 255)');

    p.useBackgroundColor = false;
    await settled();
    await nextMicrotask();
    assert.strictEqual(bg(), 'rgb(0, 0, 0)');

    p.useBackgroundColor = true;
    await settled();
    await nextMicrotask();
    assert.strictEqual(bg(), 'rgb(255, 255, 255)');
  });
});

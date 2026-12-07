/* eslint-disable @typescript-eslint/unbound-method -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/variant-stagger-order.test.tsx (MIT).
 *
 * A parent's variant change gives each child a delay from its place among
 * its siblings. Their document order is worked out once for the dispatch,
 * and not at all when no delay depends on it.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import { motion, motionValue, type MotionValue } from 'ember-motion';
import { nextFrame, wait } from './-utils.ts';

const childVariants = { a: { opacity: 1 }, b: { opacity: 0.5 } };

async function renderList(transition: unknown, values: MotionValue<number>[]) {
  const p = trackedObject({ label: 'a' });
  const variants = { a: { transition }, b: { transition } };
  await render(
    <template>
      <motion.div @animate={{p.label}} @variants={{variants}}>
        {{#each values as |opacity|}}
          <motion.div
            @style={{hash opacity=opacity}}
            @variants={{childVariants}}
            @transition={{hash type=false}}
          />
        {{/each}}
      </motion.div>
    </template>,
  );
  return p;
}

/** Count compareDocumentPosition calls made while `fn` runs. */
async function count(fn: () => Promise<void>) {
  const original = Node.prototype.compareDocumentPosition;
  let calls = 0;
  Node.prototype.compareDocumentPosition = function (this: Node, other: Node) {
    calls++;
    return original.call(this, other);
  };
  try {
    await fn();
  } finally {
    Node.prototype.compareDocumentPosition = original;
  }
  return calls;
}

module('ported(react) | motion | variant children order', function (hooks) {
  setupRenderingTest(hooks);

  const values = Array.from({ length: 100 }, () => motionValue(1));

  test("isn't sorted when no delay depends on it", async function (assert) {
    const p = await renderList({ delayChildren: 0.1 }, values);
    await nextFrame();
    const calls = await count(async () => {
      p.label = 'b';
      await settled();
    });
    assert.strictEqual(calls, 0);
  });

  test('is sorted once for a stagger', async function (assert) {
    const p = await renderList({ staggerChildren: 0.01 }, values);
    await nextFrame();
    const calls = await count(async () => {
      p.label = 'b';
      await settled();
    });
    // One sort of 100 children, not one per child
    assert.ok(calls > 0, String(calls));
    assert.ok(calls < 1000, String(calls));
  });

  test('staggers children in document order, reversed and by function', async function (assert) {
    const starts: number[][] = [[], [], []];
    const transitions = [
      { staggerChildren: 0.1 },
      { staggerChildren: 0.1, staggerDirection: -1 },
      { delayChildren: (i: number, n: number) => (n - i) / 10 },
    ];
    for (let t = 0; t < transitions.length; t++) {
      const vals = Array.from({ length: 3 }, () => motionValue(1));
      const p = await renderList(transitions[t], vals);
      await nextFrame();
      const started = performance.now();
      vals.forEach((v, i) =>
        v.on('change', () => {
          starts[t]![i] ??= performance.now() - started;
        }),
      );
      p.label = 'b';
      await settled();
      await wait(450);
    }
    const isIncreasing = (a: number[]) => a[0]! < a[1]! && a[1]! < a[2]!;
    const isDecreasing = (a: number[]) => a[0]! > a[1]! && a[1]! > a[2]!;
    assert.true(isIncreasing(starts[0]!), JSON.stringify(starts[0]));
    assert.true(isDecreasing(starts[1]!), JSON.stringify(starts[1]));
    assert.true(isDecreasing(starts[2]!), JSON.stringify(starts[2]));
  });
});

/**
 * Ported from framer-motion src/components/Reorder/utils/__tests__/check-reorder.test.ts
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { moveItem } from 'motion-utils';
import {
  checkReorder,
  keyTarget,
} from '../../../../src/-private/reorder/check-reorder.ts';
import { detectAxis } from '../../../../src/-private/reorder/detect-axis.ts';
import type { ItemData } from '../../../../src/-private/reorder/types.ts';

const wrapped: ItemData<string>[] = [
  { value: 'a', layout: { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } } },
  {
    value: 'b',
    layout: { x: { min: 100, max: 200 }, y: { min: 0, max: 100 } },
  },
  {
    value: 'c',
    layout: { x: { min: 0, max: 100 }, y: { min: 100, max: 200 } },
  },
  {
    value: 'd',
    layout: { x: { min: 100, max: 200 }, y: { min: 100, max: 200 } },
  },
];

const values = (order: ItemData<string>[]) => order.map(({ value }) => value);

module('react | Reorder | layout utils', function () {
  test('detects horizontal, vertical, and wrapped layouts', function (assert) {
    assert.strictEqual(
      detectAxis(wrapped.slice(0, 2).map(({ layout }) => layout)),
      'x',
    );
    assert.strictEqual(
      detectAxis([wrapped[0]!.layout, wrapped[2]!.layout]),
      'y',
    );
    assert.strictEqual(detectAxis(wrapped.map(({ layout }) => layout)), 'xy');
  });

  test('moves into a wrapped row', function (assert) {
    assert.deepEqual(
      values(
        checkReorder(wrapped, 'a', { x: 100, y: 100 }, { x: 1, y: 1 }, 'xy'),
      ),
      ['b', 'c', 'd', 'a'],
    );
  });

  test('waits until the dragged center crosses a large gap', function (assert) {
    const spaced = [
      wrapped[0]!,
      {
        value: 'b',
        layout: { x: { min: 200, max: 300 }, y: { min: 0, max: 100 } },
      },
    ];
    assert.strictEqual(
      checkReorder(spaced, 'a', { x: 100, y: 0 }, { x: 1, y: 0 }, 'xy'),
      spaced,
    );
    assert.deepEqual(
      values(checkReorder(spaced, 'a', { x: 101, y: 0 }, { x: 1, y: 0 }, 'xy')),
      ['b', 'a'],
    );
  });

  const box = (x0: number, x1: number, y0: number, y1: number) => ({
    x: { min: x0, max: x1 },
    y: { min: y0, max: y1 },
  });

  for (const [direction, layout] of [
    [
      'ltr',
      [
        { value: 'first', layout: box(0, 80, 0, 80) },
        { value: 'dragged', layout: box(100, 180, 0, 80) },
        { value: 'next', layout: box(0, 80, 100, 180) },
      ],
    ],
    [
      'rtl',
      [
        { value: 'first', layout: box(100, 180, 0, 80) },
        { value: 'dragged', layout: box(0, 80, 0, 80) },
        { value: 'next', layout: box(100, 180, 100, 180) },
      ],
    ],
  ] as const) {
    test(`inserts into the empty end of a wrapped ${direction} row`, function (assert) {
      assert.deepEqual(
        values(
          checkReorder(
            [...layout] as ItemData<string>[],
            'dragged',
            { x: 0, y: 100 },
            { x: 0, y: 0 },
            'xy',
            direction,
          ),
        ),
        ['first', 'next', 'dragged'],
      );
    });
  }

  test('preserves single-axis reorder thresholds', function (assert) {
    const horizontal = wrapped.slice(0, 2);
    assert.strictEqual(
      checkReorder(horizontal, 'a', { x: 100, y: 0 }, { x: 1, y: 0 }, 'y'),
      horizontal,
    );
    assert.deepEqual(
      values(
        checkReorder(horizontal, 'a', { x: 51, y: 0 }, { x: 1, y: 0 }, 'x'),
      ),
      ['b', 'a'],
    );
  });

  test('moves by the row drawn above or below, not the next in order', function (assert) {
    /**
     * flex-wrap: wrap-reverse draws the first row at the bottom:
     * c
     * a b
     */
    const square = (x: number, y: number) => ({
      x: { min: x, max: x + 100 },
      y: { min: y, max: y + 100 },
    });
    const reversed: ItemData<string>[] = [
      { value: 'a', layout: square(0, 100) },
      { value: 'b', layout: square(100, 100) },
      { value: 'c', layout: square(0, 0) },
    ];
    const move = (value: string, key: number) => {
      const index = reversed.findIndex((item) => item.value === value);
      const target = keyTarget(reversed, index, key, 'xy', false);
      return (target < 0 ? reversed : moveItem(reversed, index, target))
        .map((item) => item.value)
        .join('');
    };

    // Up from a goes to c's row, Down from c to a's
    assert.strictEqual(move('a', 0), 'bca');
    assert.strictEqual(move('c', 2), 'cab');
    // Nothing below a or above c
    assert.strictEqual(move('a', 2), 'abc');
    assert.strictEqual(move('c', 0), 'abc');
  });
});

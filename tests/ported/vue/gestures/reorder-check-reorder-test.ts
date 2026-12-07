/**
 * Ported from motion-v src/components/reorder/__tests__/check-reorder.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 */
import { module, test } from 'qunit';
import { moveItem } from 'motion-utils';
import {
  checkReorder,
  keyTarget,
} from '../../../../src/-private/reorder/check-reorder.ts';
import { detectAxis } from '../../../../src/-private/reorder/detect-axis.ts';
import type { ItemData } from '../../../../src/-private/reorder/types.ts';

function itemData(
  value: string,
  xMin: number,
  xMax: number,
  yMin: number,
  yMax: number,
): ItemData<string> {
  return {
    value,
    layout: {
      x: { min: xMin, max: xMax },
      y: { min: yMin, max: yMax },
    },
  };
}

module('vue | Reorder | checkReorder', function () {
  module('one dimension', function () {
    // a: x[0,100]  b: x[110,120]  c: x[130,230]  (all y[0,100])
    const order = [
      itemData('a', 0, 100, 0, 100),
      itemData('b', 110, 120, 0, 100),
      itemData('c', 130, 230, 0, 100),
    ];
    const values = () => order.map((item) => item.value);

    test('returns same array if velocity is 0', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 116, y: 0 },
        { x: 0, y: 0 },
        'x',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns same array if value not found', function (assert) {
      const newOrder = checkReorder(
        order,
        'd',
        { x: 116, y: 0 },
        { x: 1, y: 0 },
        'x',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns same array if nextItem not found', function (assert) {
      const newOrder = checkReorder(
        order,
        'c',
        { x: 300, y: 0 },
        { x: 1, y: 0 },
        'x',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns same array if item has not passed the next item center', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 14, y: 0 },
        { x: 2, y: 0 },
        'x',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns reordered array if item has moved right', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 16, y: 0 },
        { x: 1.5, y: 0 },
        'x',
      );
      assert.notStrictEqual(newOrder, order);
      assert.deepEqual(
        newOrder.map((item) => item.value),
        ['b', 'a', 'c'],
      );
    });

    test('returns reordered array if item has moved down', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 0, y: 15 },
        { x: 0, y: 1 },
        'y',
      );
      assert.deepEqual(
        newOrder.map((item) => item.value),
        ['b', 'a', 'c'],
      );
    });

    test('returns reordered array if item has moved left', function (assert) {
      const newOrder = checkReorder(
        order,
        'b',
        { x: -61, y: 0 },
        { x: -2, y: 0 },
        'x',
      );
      assert.deepEqual(
        newOrder.map((item) => item.value),
        ['b', 'a', 'c'],
      );
    });

    test('returns reordered array if item has moved up', function (assert) {
      const newOrder = checkReorder(
        order,
        'b',
        { x: 0, y: -61 },
        { x: 0, y: -1 },
        'y',
      );
      assert.deepEqual(
        newOrder.map((item) => item.value),
        ['b', 'a', 'c'],
      );
    });

    test('does not mutate the input order', function (assert) {
      checkReorder(order, 'a', { x: 16, y: 0 }, { x: 1.5, y: 0 }, 'x');
      assert.deepEqual(values(), ['a', 'b', 'c']);
    });
  });

  module('two dimensions', function () {
    // line 1 (y[0,100]):  a: x[0,100]   b: x[110,120]  c: x[130,230]
    // line 2 (y[110,120]): d: x[0,100]  e: x[110,120]
    const order = [
      itemData('a', 0, 100, 0, 100),
      itemData('b', 110, 120, 0, 100),
      itemData('c', 130, 230, 0, 100),
      itemData('d', 0, 100, 110, 120),
      itemData('e', 110, 120, 110, 120),
    ];
    const valuesOf = (items: ItemData<string>[]) =>
      items.map((item) => item.value);

    test('returns reordered array if item has moved left within its line', function (assert) {
      const newOrder = checkReorder(
        order,
        'e',
        { x: -61, y: 0 },
        { x: -1, y: 0 },
        'xy',
      );
      assert.deepEqual(valuesOf(newOrder), ['a', 'b', 'c', 'e', 'd']);
    });

    test('returns reordered array if item has moved right within its line', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 63, y: 0 },
        { x: 1, y: 0 },
        'xy',
      );
      assert.deepEqual(valuesOf(newOrder), ['b', 'a', 'c', 'd', 'e']);
    });

    test('returns same array if first item of a line is moved left', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: -1, y: 0 },
        { x: 1, y: 0 },
        'xy',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns same array if last item of a line is moved right', function (assert) {
      const newOrder = checkReorder(
        order,
        'c',
        { x: 1, y: 0 },
        { x: 5, y: 0 },
        'xy',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns reordered array if item has moved up to the previous line', function (assert) {
      const newOrder = checkReorder(
        order,
        'e',
        { x: 0, y: -61 },
        { x: 0, y: -1 },
        'xy',
      );
      assert.deepEqual(valuesOf(newOrder), ['a', 'b', 'e', 'c', 'd']);
    });

    test('returns reordered array if item has moved down to the next line', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 0, y: 62 },
        { x: 0, y: 1 },
        'xy',
      );
      assert.deepEqual(valuesOf(newOrder), ['b', 'c', 'd', 'a', 'e']);
    });

    test('returns same array if item is moved up from the first line', function (assert) {
      const newOrder = checkReorder(
        order,
        'a',
        { x: 0, y: -61 },
        { x: 0, y: -1 },
        'xy',
      );
      assert.strictEqual(newOrder, order);
    });

    test('returns same array if item is moved down from the last line', function (assert) {
      const newOrder = checkReorder(
        order,
        'e',
        { x: 0, y: 62 },
        { x: 0, y: 1 },
        'xy',
      );
      assert.strictEqual(newOrder, order);
    });

    test('inserts after the hovered item when direction is rtl', function (assert) {
      const ltrOrder = checkReorder(
        order,
        'a',
        { x: 0, y: 62 },
        { x: 0, y: 1 },
        'xy',
        'ltr',
      );
      const rtlOrder = checkReorder(
        order,
        'a',
        { x: 0, y: 62 },
        { x: 0, y: 1 },
        'xy',
        'rtl',
      );
      assert.deepEqual(valuesOf(ltrOrder), ['b', 'c', 'd', 'a', 'e']);
      assert.deepEqual(valuesOf(rtlOrder), ['b', 'c', 'd', 'e', 'a']);
    });
  });
});

module('vue | Reorder | detectAxis', function () {
  test('detects axis of horizontally-arranged items', function (assert) {
    assert.strictEqual(
      detectAxis([
        { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } },
        { x: { min: 100, max: 200 }, y: { min: 0, max: 100 } },
      ]),
      'x',
    );

    assert.strictEqual(
      detectAxis([
        { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } },
        { x: { min: 101, max: 200 }, y: { min: 40, max: 60 } },
      ]),
      'x',
    );
  });

  test('detects axis of vertically-arranged items', function (assert) {
    assert.strictEqual(
      detectAxis([
        { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } },
        { x: { min: 0, max: 200 }, y: { min: 100, max: 200 } },
      ]),
      'y',
    );

    assert.strictEqual(
      detectAxis([
        { x: { min: 40, max: 60 }, y: { min: 0, max: 100 } },
        { x: { min: 0, max: 100 }, y: { min: 100, max: 200 } },
      ]),
      'y',
    );
  });

  test('detects xy for grid-arranged items', function (assert) {
    assert.strictEqual(
      detectAxis([
        { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } },
        { x: { min: 200, max: 300 }, y: { min: 0, max: 100 } },
        { x: { min: 0, max: 100 }, y: { min: 200, max: 300 } },
      ]),
      'xy',
    );

    // Diagonally-arranged items are separated on both axes
    assert.strictEqual(
      detectAxis([
        { x: { min: 0, max: 100 }, y: { min: 0, max: 100 } },
        { x: { min: 200, max: 300 }, y: { min: 200, max: 300 } },
      ]),
      'xy',
    );
  });

  test('defaults to y for single or no measured items', function (assert) {
    assert.strictEqual(
      detectAxis([{ x: { min: 0, max: 100 }, y: { min: 0, max: 100 } }]),
      'y',
    );

    assert.strictEqual(detectAxis([]), 'y');
  });
});

module('vue | Reorder | keyTarget', function () {
  // a b c
  const row = [
    itemData('a', 0, 100, 0, 100),
    itemData('b', 100, 200, 0, 100),
    itemData('c', 200, 300, 0, 100),
  ];

  test('steps along the order and swaps left and right in RTL', function (assert) {
    assert.strictEqual(keyTarget(row, 0, 3, 'x', false), 1);
    assert.strictEqual(keyTarget(row, 1, 1, 'x', false), 0);
    assert.strictEqual(keyTarget(row, 0, 1, 'x', true), 1);
    assert.strictEqual(keyTarget(row, 1, 3, 'x', true), 0);
    assert.strictEqual(keyTarget(row, 0, 2, 'y', false), 1);
    assert.strictEqual(keyTarget(row, 1, 0, 'y', false), 0);
  });

  test('returns -1 when there is nowhere to go', function (assert) {
    assert.strictEqual(keyTarget(row, 0, 0, 'y', false), -1);
    assert.strictEqual(keyTarget(row, 2, 2, 'y', false), -1);
    assert.strictEqual(keyTarget(row, -1, 2, 'y', false), -1);
  });

  test('goes to the nearest item across in the row above or below', function (assert) {
    // a b c
    // d e f
    // g h
    const grid = [
      itemData('a', 0, 100, 0, 100),
      itemData('b', 100, 200, 0, 100),
      itemData('c', 200, 300, 0, 100),
      itemData('d', 0, 100, 100, 200),
      itemData('e', 100, 200, 100, 200),
      itemData('f', 200, 300, 100, 200),
      itemData('g', 0, 100, 200, 300),
      itemData('h', 100, 200, 200, 300),
    ];

    assert.strictEqual(keyTarget(grid, 4, 0, 'xy', false), 1);
    assert.strictEqual(keyTarget(grid, 4, 2, 'xy', false), 7);
    assert.strictEqual(keyTarget(grid, 0, 0, 'xy', false), -1);
    assert.strictEqual(keyTarget(grid, 7, 2, 'xy', false), -1);
  });

  test('moves by the row drawn above or below, not the next in order', function (assert) {
    // flex-wrap: wrap-reverse draws the first row at the bottom:
    // c
    // a b
    const reversed = [
      itemData('a', 0, 100, 100, 200),
      itemData('b', 100, 200, 100, 200),
      itemData('c', 0, 100, 0, 100),
    ];
    const move = (value: string, key: number) => {
      const index = reversed.findIndex((item) => item.value === value);
      const target = keyTarget(reversed, index, key, 'xy', false);
      return (target < 0 ? reversed : moveItem(reversed, index, target))
        .map((item) => item.value)
        .join('');
    };

    assert.strictEqual(move('a', 0), 'bca');
    assert.strictEqual(move('c', 2), 'cab');
    assert.strictEqual(move('a', 2), 'abc');
    assert.strictEqual(move('c', 0), 'abc');
  });
});

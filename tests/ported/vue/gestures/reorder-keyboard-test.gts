/**
 * Ported from motion-v src/components/reorder/__tests__/keyboard.test.tsx and
 * keyboard-reorder.test.tsx (MIT, Copyright (c) 2024 Rick Huang).
 *
 * Items are laid out for real instead of registered with mocked layouts.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { Reorder, motionValue } from 'ember-motion';
import { setupFullScreenContainer } from '../../react/gestures/-utils.ts';
import { nextFrames } from './-utils.ts';
import {
  byTestId,
  focus,
  focused,
  isGrabbed,
  order,
  press,
  renderGroup,
  spy,
} from './-reorder-helpers.gts';

const noop = () => {};

const tabIndexes = () =>
  Array.from(document.querySelectorAll<HTMLElement>('#ember-testing li')).map(
    (li) => li.tabIndex,
  );

module('vue | Reorder | keyboard focus', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  test('puts one item in the tab order, the first until one is focused', async function (assert) {
    await renderGroup();
    assert.deepEqual(tabIndexes(), [0, -1, -1]);

    await focus(byTestId('c'));
    assert.deepEqual(tabIndexes(), [-1, -1, 0]);

    // Focus inside an item makes it the one in the tab order
    await focus(byTestId('b-input'));
    assert.deepEqual(tabIndexes(), [-1, 0, -1]);
  });

  test('lets items override tabIndex', async function (assert) {
    await renderGroup({ initial: ['a'], itemProps: { tabIndex: -1 } });
    assert.strictEqual(byTestId('a').tabIndex, -1);
  });

  test('makes the first rendered item the tab stop', async function (assert) {
    class State {
      @tracked values = ['a', 'b', 'c'];
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{noop}}>
          <Reorder.Item @value="b" data-testid="b" />
          <Reorder.Item @value="c" data-testid="c" />
          <Reorder.Item @value="new" data-testid="new" />
        </Reorder.Group>
      </template>,
    );
    // "a" isn't rendered (e.g. virtualized), and "new" isn't in values
    assert.strictEqual(byTestId('b').tabIndex, 0);
    assert.strictEqual(byTestId('c').tabIndex, -1);
    assert.strictEqual(byTestId('new').tabIndex, 0);

    // The focused item stays the tab stop until it's unrendered
    await focus(byTestId('c'));
    s.values = ['a', 'b', 'c', 'new'];
    await settled();
    assert.strictEqual(byTestId('b').tabIndex, -1);
    assert.strictEqual(byTestId('c').tabIndex, 0);
    assert.strictEqual(byTestId('new').tabIndex, -1);
  });

  test('moves the tab stop on when its item is unrendered', async function (assert) {
    class State {
      @tracked shown = ['a', 'b', 'c'];
    }
    const s = new State();
    const values = ['a', 'b', 'c'];
    await render(
      <template>
        <Reorder.Group @values={{values}} @onReorder={{noop}}>
          {{#each s.shown as |value|}}
            <Reorder.Item @value={{value}} data-testid={{value}} />
          {{/each}}
        </Reorder.Group>
      </template>,
    );
    assert.strictEqual(byTestId('a').tabIndex, 0);

    s.shown = ['b', 'c'];
    await settled();
    assert.strictEqual(byTestId('b').tabIndex, 0);
  });

  test('keeps the tab stop when an item outside values is focused', async function (assert) {
    const values = ['a', 'b'];
    await render(
      <template>
        <Reorder.Group @values={{values}} @onReorder={{noop}}>
          <Reorder.Item @value="a" data-testid="a" />
          <Reorder.Item @value="b" data-testid="b" />
          <Reorder.Item @value="new" data-testid="new" />
        </Reorder.Group>
      </template>,
    );
    await focus(byTestId('b'));
    await focus(byTestId('new'));
    assert.strictEqual(byTestId('a').tabIndex, -1);
    assert.strictEqual(byTestId('b').tabIndex, 0);
  });

  test('moves focus past values that are not rendered', async function (assert) {
    class State {
      @tracked shown = ['a', 'b', 'c'];
    }
    const s = new State();
    const values = ['a', 'b', 'c'];
    await render(
      <template>
        <Reorder.Group @values={{values}} @onReorder={{noop}}>
          {{#each s.shown as |value|}}
            <Reorder.Item @value={{value}} data-testid={{value}} />
          {{/each}}
        </Reorder.Group>
      </template>,
    );
    // b has been measured, then unrendered
    s.shown = ['a', 'c'];
    await settled();
    await focus(byTestId('a'));
    await press(byTestId('a'), 'ArrowDown');
    assert.strictEqual(focused(), 'c');
  });

  test('moves focus with arrows until an item is grabbed', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    await focus(byTestId('a'));

    assert.false(await press(byTestId('a'), 'ArrowDown'));
    assert.strictEqual(focused(), 'b');
    assert.strictEqual(byTestId('b').tabIndex, 0);
    assert.strictEqual(byTestId('a').tabIndex, -1);

    await press(byTestId('b'), 'ArrowDown');
    assert.strictEqual(focused(), 'c');
    // Nothing past the end, and arrows across the axis are the browser's
    assert.false(await press(byTestId('c'), 'ArrowDown'));
    assert.strictEqual(focused(), 'c');
    assert.true(await press(byTestId('c'), 'ArrowLeft'));

    await press(byTestId('c'), 'ArrowUp');
    assert.strictEqual(focused(), 'b');
    assert.strictEqual(onUpdateValues.calls.length, 0);
  });

  test('leaves Escape to the browser when nothing is grabbed', async function (assert) {
    await renderGroup();
    assert.true(await press(byTestId('a'), 'Escape'));
  });

  test('moves focus by row in a grid', async function (assert) {
    await renderGroup({
      axis: 'xy',
      grid: true,
      initial: ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
    });
    // a b c
    // d e f
    // g h
    const e = byTestId('e');
    await focus(e);

    assert.false(await press(e, 'ArrowUp'));
    assert.strictEqual(focused(), 'b');

    await press(byTestId('b'), 'ArrowDown');
    assert.strictEqual(focused(), 'e');

    await press(e, 'ArrowDown');
    assert.strictEqual(focused(), 'h');

    // Nothing below the last row
    assert.false(await press(byTestId('h'), 'ArrowDown'));
    assert.strictEqual(focused(), 'h');

    // Left and Right still move one place
    await press(byTestId('h'), 'ArrowLeft');
    assert.strictEqual(focused(), 'g');
  });
});

module('vue | Reorder | keyboard reordering', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  test('grabs with Space, moves with arrows, and drops with Space', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');

    assert.false(await press(a, ' '));
    assert.true(isGrabbed(a));
    assert.strictEqual(onUpdateValues.calls.length, 0);

    assert.false(await press(a, 'ArrowDown'));
    assert.deepEqual(onUpdateValues.lastCall(), [['b', 'a', 'c'], 'a']);
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.true(isGrabbed(a));

    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);
    await press(a, 'ArrowUp');
    assert.deepEqual(order(), ['b', 'a', 'c']);

    assert.false(await press(a, ' '));
    assert.false(isGrabbed(a));
    assert.deepEqual(order(), ['b', 'a', 'c']);

    // Dropped: arrows move focus again
    await focus(a);
    await press(a, 'ArrowDown');
    assert.strictEqual(focused(), 'c');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.strictEqual(onUpdateValues.calls.length, 3);
  });

  test('leaves Enter alone so it keeps its tap meaning', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const b = byTestId('b');

    assert.true(await press(b, 'Enter'));
    assert.false(isGrabbed(b));
    await press(b, 'ArrowUp');
    assert.strictEqual(onUpdateValues.calls.length, 0);
  });

  test('ignores a held Space', async function (assert) {
    await renderGroup();
    const a = byTestId('a');

    await press(a, ' ');
    assert.false(await press(a, ' ', { repeat: true }));
    assert.true(isGrabbed(a));
  });

  test('cancels with Escape, restoring the order from the grab', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);

    assert.false(await press(a, 'Escape'));
    assert.deepEqual(onUpdateValues.lastCall(), [['a', 'b', 'c'], 'a']);
    assert.deepEqual(order(), ['a', 'b', 'c']);
    assert.false(isGrabbed(a));

    // Dropped, so the arrow moves focus, not the item
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['a', 'b', 'c']);
  });

  test('restores the order from the latest grab', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    await press(a, ' ');
    await press(a, ' ');
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);

    assert.false(await press(a, 'Escape'));
    assert.deepEqual(onUpdateValues.lastCall(), [['b', 'a', 'c'], 'a']);
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.false(isGrabbed(a));

    await press(a, ' ');
    assert.false(await press(a, 'Escape'));
    assert.strictEqual(onUpdateValues.calls.length, 3);
  });

  test('cancelling without a move does not reorder', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');

    await press(a, ' ');
    assert.false(await press(a, 'Escape'));
    assert.false(isGrabbed(a));
    assert.strictEqual(onUpdateValues.calls.length, 0);
  });

  test('drops on blur and keeps focus through keyed reorders', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');
    await focus(a);
    await press(a, ' ');
    await press(a, 'ArrowDown');

    assert.strictEqual(document.activeElement, a);
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.true(isGrabbed(a));

    await focus(byTestId('c'));
    assert.false(isGrabbed(a));
    assert.deepEqual(order(), ['b', 'a', 'c']);

    await focus(a);
    // Dropped, so the arrow moves focus, not the item
    assert.false(await press(a, 'ArrowDown'));
    assert.strictEqual(focused(), 'c');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.strictEqual(onUpdateValues.calls.length, 1);
  });

  test('ignores arrows across the axis and other keys while grabbed', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const b = byTestId('b');

    await press(b, ' ');
    for (const key of ['ArrowLeft', 'ArrowRight', 'Tab', 'a']) {
      assert.true(await press(b, key), key);
    }
    assert.strictEqual(onUpdateValues.calls.length, 0);
    assert.true(isGrabbed(b));
  });

  test('ignores keys with Alt, Ctrl or Meta held', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const a = byTestId('a');
    const modifiers = ['altKey', 'ctrlKey', 'metaKey'];

    for (const modifier of modifiers) {
      assert.true(await press(a, ' ', { [modifier]: true }), modifier);
    }
    assert.false(isGrabbed(a));

    await press(a, ' ');
    for (const modifier of modifiers) {
      assert.true(await press(a, 'ArrowDown', { [modifier]: true }), modifier);
      assert.true(await press(a, 'Escape', { [modifier]: true }), modifier);
    }
    assert.strictEqual(onUpdateValues.calls.length, 0);
    assert.true(isGrabbed(a));

    await press(a, 'ArrowDown');
    assert.deepEqual(onUpdateValues.lastCall(), [['b', 'a', 'c'], 'a']);
  });

  test('does nothing past either end', async function (assert) {
    const { onUpdateValues } = await renderGroup();

    await press(byTestId('a'), ' ');
    assert.false(await press(byTestId('a'), 'ArrowUp'));
    await press(byTestId('c'), ' ');
    assert.false(await press(byTestId('c'), 'ArrowDown'));
    assert.strictEqual(onUpdateValues.calls.length, 0);
  });

  test('moves with left and right on the x axis', async function (assert) {
    await renderGroup({ axis: 'x' });
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowRight');
    assert.deepEqual(order(), ['b', 'a', 'c']);

    assert.true(await press(a, 'ArrowDown'));
    assert.deepEqual(order(), ['b', 'a', 'c']);

    await press(a, 'ArrowLeft');
    assert.deepEqual(order(), ['a', 'b', 'c']);
  });

  test('flips left and right in RTL', async function (assert) {
    await renderGroup({ axis: 'x', dir: 'rtl' });

    await press(byTestId('a'), ' ');
    await press(byTestId('a'), 'ArrowLeft');
    assert.deepEqual(order(), ['b', 'a', 'c']);
  });

  test('accepts every arrow on the xy axis', async function (assert) {
    await renderGroup({ axis: 'xy' });
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowRight');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);
    await press(a, 'ArrowUp');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    await press(a, 'ArrowLeft');
    assert.deepEqual(order(), ['a', 'b', 'c']);
  });

  test('moves up and down by row in a grid', async function (assert) {
    await renderGroup({
      axis: 'xy',
      grid: true,
      initial: ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
    });
    const e = byTestId('e');
    await press(e, ' ');

    /**
     * a b c
     * d e f
     * g h
     */
    const steps: [string, string][] = [
      // Up takes b's slot above, not d's beside
      ['ArrowUp', 'aebcdfgh'],
      // Nothing above the first row
      ['ArrowUp', 'aebcdfgh'],
      ['ArrowDown', 'abcdefgh'],
      // Into the short last row, by the column it's nearest
      ['ArrowDown', 'abcdfghe'],
      // Nothing below the last row
      ['ArrowDown', 'abcdfghe'],
      // Left and Right still move one place
      ['ArrowLeft', 'abcdfgeh'],
      ['ArrowUp', 'abcedfgh'],
    ];

    for (const [key, expected] of steps) {
      // Let the moved items measure their new layout
      await nextFrames(1);
      await press(e, key);
      assert.strictEqual(order().join(''), expected, key);
    }
  });

  test('ignores keys from inside the item', async function (assert) {
    const { onUpdateValues } = await renderGroup();
    const input = byTestId('a-input');

    assert.true(await press(input, ' '));
    assert.true(await press(input, 'Enter'));
    assert.false(isGrabbed(byTestId('a')));

    await press(byTestId('a'), ' ');
    assert.true(await press(input, 'ArrowDown'));
    assert.true(await press(input, 'Escape'));
    assert.strictEqual(onUpdateValues.calls.length, 0);
    assert.true(isGrabbed(byTestId('a')));
  });

  test('lets the item onKeyDown prevent grabbing and moving', async function (assert) {
    let prevent = true;
    const onKeyDown = spy((event: KeyboardEvent) => {
      if (prevent) event.preventDefault();
    });
    const { onUpdateValues } = await renderGroup({ itemProps: { onKeyDown } });
    const a = byTestId('a');

    await press(a, ' ');
    assert.strictEqual(onKeyDown.calls.length, 1);
    assert.false(isGrabbed(a));

    prevent = false;
    await press(a, ' ');
    assert.true(isGrabbed(a));

    prevent = true;
    assert.false(await press(a, 'ArrowDown'));
    assert.false(await press(a, 'Escape'));
    assert.strictEqual(onUpdateValues.calls.length, 0);
    assert.true(isGrabbed(a));
  });

  test('keeps focus and the grab on the moved item', async function (assert) {
    await renderGroup();
    const b = byTestId('b');

    await focus(b);
    await press(b, ' ');
    await press(b, 'ArrowUp');
    assert.strictEqual(document.activeElement, b);
    assert.true(isGrabbed(b));

    await press(b, 'ArrowDown');
    await press(b, 'ArrowDown');
    assert.strictEqual(document.activeElement, b);
    assert.true(isGrabbed(b));
  });

  test('skips and keeps unrendered values in place', async function (assert) {
    const onUpdateValues = spy();
    class State {
      @tracked values = ['a', 'hidden', 'b'];
      onReorder = (newOrder: string[], moved: string) => {
        onUpdateValues(newOrder, moved);
        this.values = newOrder;
      };
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{s.onReorder}}>
          <Reorder.Item @value="a" data-testid="a" />
          <Reorder.Item @value="b" data-testid="b" />
        </Reorder.Group>
      </template>,
    );

    await press(byTestId('a'), ' ');
    await press(byTestId('a'), 'ArrowDown');
    // As with drag, "a" and "b" swap slots and "hidden" keeps its own
    assert.deepEqual(onUpdateValues.lastCall(), [['b', 'hidden', 'a'], 'a']);

    // The app has since moved "hidden" too: cancelling only restores
    // the rendered items, into the slots they now hold
    s.values = ['hidden', 'b', 'a'];
    await settled();
    await press(byTestId('a'), 'Escape');
    assert.deepEqual(onUpdateValues.lastCall(), [['hidden', 'a', 'b'], 'a']);
  });

  test('cancelling keeps values added since the grab in their slots', async function (assert) {
    const onUpdateValues = spy();
    class State {
      @tracked values = ['a', 'b', 'c'];
      onReorder = (newOrder: string[], moved: string) => {
        onUpdateValues(newOrder, moved);
        this.values = newOrder;
      };
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{s.onReorder}}>
          {{#each s.values as |value|}}
            <Reorder.Item @value={{value}} data-testid={{value}} />
          {{/each}}
        </Reorder.Group>
      </template>,
    );

    await press(byTestId('b'), ' ');
    s.values = ['new', 'a', 'b', 'c', 'end'];
    await settled();
    await nextFrames(1);
    await press(byTestId('b'), 'ArrowDown');
    assert.deepEqual(onUpdateValues.lastCall(), [
      ['new', 'a', 'c', 'b', 'end'],
      'b',
    ]);

    s.values = ['new', 'a', 'c', 'b', 'end'];
    await settled();
    await nextFrames(1);
    await press(byTestId('b'), 'Escape');
    assert.deepEqual(onUpdateValues.lastCall(), [
      ['new', 'a', 'b', 'c', 'end'],
      'b',
    ]);
  });

  test('commits measured values to their current slots', async function (assert) {
    const { onUpdateValues } = await renderGroup({
      initial: ['a', 'hidden', 'b'],
      unrendered: ['hidden'],
    });
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    assert.deepEqual(onUpdateValues.lastCall(), [['b', 'hidden', 'a'], 'a']);
  });

  test('activates whileDrag without firing pointer drag callbacks', async function (assert) {
    const onDragStart = spy();
    const onDragEnd = spy();
    const opacity = motionValue(1);
    await renderGroup({
      itemProps: {
        onDragStart,
        onDragEnd,
        transition: { type: false },
        initial: { opacity: 1 },
        animate: { opacity: 1 },
        style: { opacity },
      },
    });
    const a = byTestId('a');

    await press(a, ' ');
    await nextFrames(1);
    assert.strictEqual(opacity.get(), 0.5);

    await press(a, ' ');
    await nextFrames(2);
    assert.strictEqual(opacity.get(), 1);
    assert.strictEqual(onDragStart.calls.length, 0);
    assert.strictEqual(onDragEnd.calls.length, 0);

    await press(a, ' ');
    a.focus();
    a.blur();
    await settled();
    await nextFrames(2);
    assert.strictEqual(opacity.get(), 1);
    assert.strictEqual(onDragStart.calls.length, 0);
    assert.strictEqual(onDragEnd.calls.length, 0);
  });
});

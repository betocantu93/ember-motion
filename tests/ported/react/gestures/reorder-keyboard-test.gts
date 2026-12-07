/**
 * Ported from framer-motion src/components/Reorder/__tests__/keyboard.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 *
 * `press` awaits Ember's render, as `act()` waits for React's. Items are
 * laid out for real: the grid test uses a CSS grid rather than a mocked
 * getBoundingClientRect.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { Reorder, motionValue, type ReorderAxis } from 'ember-motion';
import { visualElementStore } from 'motion-dom';
import { keyDown, nextFrame, setupFullScreenContainer, spy } from './-utils.ts';

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

const focused = () => document.activeElement?.getAttribute('data-testid');

const order = () =>
  Array.from(document.querySelectorAll('#ember-testing li')).map((li) =>
    li.getAttribute('data-testid'),
  );

const tabIndexes = () =>
  Array.from(document.querySelectorAll<HTMLElement>('#ember-testing li')).map(
    (li) => li.tabIndex,
  );

/**
 * Returns whether the key was left to the browser (not prevented).
 */
async function press(
  element: Element,
  key: string,
  init: KeyboardEventInit = {},
) {
  const result = keyDown(element, key, init);
  await settled();
  return result;
}

async function focus(element: HTMLElement) {
  element.focus();
  await settled();
}

/**
 * A grabbed item has its whileDrag state active. List gives items a
 * whileDrag, as only items with animation props have an animation state.
 */
const isGrabbed = (element: Element) =>
  !!visualElementStore.get(element)?.animationState?.getState().whileDrag
    .isActive;

interface ListOptions {
  initial?: string[];
  axis?: ReorderAxis;
  onReorder?: (values: string[]) => void;
  dir?: 'rtl';
  /** Styles the group's element, e.g. as a grid. */
  groupAttrStyle?: string;
  itemAttrStyle?: string;
  [key: string]: unknown;
}

const inputId = (item: string) => `${item}-input`;

async function renderList(options: ListOptions = {}) {
  const {
    initial = ['a', 'b', 'c'],
    axis = 'y',
    onReorder,
    dir,
    groupAttrStyle,
    itemAttrStyle,
    ...itemProps
  } = options;

  class State {
    @tracked items = initial;
    onReorder = (newOrder: string[]) => {
      onReorder?.(newOrder);
      this.items = newOrder;
    };
  }
  const s = new State();
  const groupStyle = dir ? { direction: dir } : undefined;
  const whileDrag = (itemProps.whileDrag as object | undefined) ?? {
    opacity: 0.5,
  };
  const p = itemProps as Record<string, any>;

  await render(
    <template>
      <Reorder.Group
        @axis={{axis}}
        @values={{s.items}}
        @style={{groupStyle}}
        @onReorder={{s.onReorder}}
        style={{groupAttrStyle}}
      >
        {{#each s.items as |item|}}
          <Reorder.Item
            @value={{item}}
            data-testid={{item}}
            style={{itemAttrStyle}}
            @whileDrag={{whileDrag}}
            @transition={{p.transition}}
            @style={{p.style}}
            @onKeyDown={{p.onKeyDown}}
            @onDragStart={{p.onDragStart}}
            @onDragEnd={{p.onDragEnd}}
          >
            {{item}}
            <input data-testid={{inputId item}} aria-label={{item}} />
          </Reorder.Item>
        {{/each}}
      </Reorder.Group>
    </template>,
  );

  return s;
}

const noop = () => {};

module('react | Reorder | keyboard', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  test('puts one item in the tab order, the first until one is focused', async function (assert) {
    await renderList();
    assert.deepEqual(tabIndexes(), [0, -1, -1]);

    await focus(byTestId('c'));
    assert.deepEqual(tabIndexes(), [-1, -1, 0]);

    // Focus inside an item makes it the one in the tab order
    await focus(byTestId('b-input'));
    assert.deepEqual(tabIndexes(), [-1, 0, -1]);
  });

  test('lets items override tabIndex', async function (assert) {
    const values = ['a'];
    await render(
      <template>
        <Reorder.Group @values={{values}} @onReorder={{noop}}>
          <Reorder.Item @value="a" tabindex="-1" />
        </Reorder.Group>
      </template>,
    );
    assert.strictEqual(
      document.querySelector<HTMLElement>('#ember-testing li')!.tabIndex,
      -1,
    );
  });

  test('makes the first rendered item the tab stop', async function (assert) {
    class State {
      @tracked values = ['a', 'b', 'c'];
    }
    const s = new State();
    // "a" isn't rendered (e.g. virtualized), and "new" isn't in values
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{noop}}>
          <Reorder.Item @value="b" data-testid="b" />
          <Reorder.Item @value="c" data-testid="c" />
          <Reorder.Item @value="new" data-testid="new" />
        </Reorder.Group>
      </template>,
    );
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

  test('moves the tab stop on when its item is unrendered below the group', async function (assert) {
    class State {
      @tracked shown = ['a', 'b', 'c'];
    }
    const s = new State();
    const values = ['a', 'b', 'c'];
    await render(
      <template>
        <Reorder.Group @values={{values}} @onReorder={{noop}}>
          <div>
            {{#each s.shown as |value|}}
              <Reorder.Item @as="div" @value={{value}} data-testid={{value}} />
            {{/each}}
          </div>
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

  test("moves focus past values that aren't rendered", async function (assert) {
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
    const onReorder = spy();
    await renderList({ onReorder });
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
    assert.strictEqual(onReorder.callCount, 0);
  });

  test('grabs with Space, moves with arrows and drops with Space', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const a = byTestId('a');

    assert.false(isGrabbed(a));
    assert.false(await press(a, ' '));
    assert.true(isGrabbed(a));
    assert.strictEqual(onReorder.callCount, 0);

    assert.false(await press(a, 'ArrowDown'));
    assert.deepEqual(onReorder.lastCall, [['b', 'a', 'c']]);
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
    assert.strictEqual(onReorder.callCount, 3);
  });

  test('moves on an arrow sent before Ember renders the grab', async function (assert) {
    await renderList();
    const a = byTestId('a');

    // A test runner can send keys faster than Ember renders
    keyDown(a, ' ');
    keyDown(a, 'ArrowDown');
    await settled();
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.true(isGrabbed(a));
  });

  test('drops when focus leaves before Ember renders the grab', async function (assert) {
    await renderList();
    const a = byTestId('a');

    await focus(a);
    keyDown(a, ' ');
    byTestId('c').focus();
    await settled();
    assert.false(isGrabbed(a));
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['a', 'b', 'c']);
  });

  test('leaves Enter alone so it keeps its tap meaning', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const b = byTestId('b');

    assert.true(await press(b, 'Enter'));
    assert.false(isGrabbed(b));
    await press(b, 'ArrowUp');
    assert.strictEqual(onReorder.callCount, 0);
  });

  test('ignores a held Space', async function (assert) {
    await renderList();
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, ' ', { repeat: true });
    assert.true(isGrabbed(a));
  });

  test('cancels with Escape, restoring the order from the grab', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);

    assert.false(await press(a, 'Escape'));
    assert.deepEqual(onReorder.lastCall, [['a', 'b', 'c']]);
    assert.deepEqual(order(), ['a', 'b', 'c']);
    assert.false(isGrabbed(a));

    // Dropped, so the arrow moves focus, not the item
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['a', 'b', 'c']);
  });

  test('restores the order from the latest grab', async function (assert) {
    await renderList();
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    await press(a, ' ');
    await press(a, ' ');
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'c', 'a']);

    await press(a, 'Escape');
    assert.deepEqual(order(), ['b', 'a', 'c']);
  });

  test("cancelling without a move doesn't reorder", async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const a = byTestId('a');

    await press(a, ' ');
    assert.false(await press(a, 'Escape'));
    assert.false(isGrabbed(a));
    assert.strictEqual(onReorder.callCount, 0);
  });

  test('leaves Escape to the browser when nothing is grabbed', async function (assert) {
    await renderList();
    assert.true(await press(byTestId('a'), 'Escape'));
  });

  test('drops, keeping the order, when focus leaves the item', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const a = byTestId('a');

    await focus(a);
    await press(a, ' ');
    await press(a, 'ArrowDown');
    assert.strictEqual(document.activeElement, a);
    assert.true(isGrabbed(a));

    await focus(byTestId('c'));
    assert.false(isGrabbed(a));
    assert.deepEqual(order(), ['b', 'a', 'c']);

    await focus(a);
    await press(a, 'ArrowDown');
    assert.deepEqual(order(), ['b', 'a', 'c']);
    assert.strictEqual(onReorder.callCount, 1);
  });

  test('ignores arrows across the axis and other keys while grabbed', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const b = byTestId('b');

    await press(b, ' ');
    for (const key of ['ArrowLeft', 'ArrowRight', 'Tab', 'a']) {
      assert.true(await press(b, key), key);
    }
    assert.strictEqual(onReorder.callCount, 0);
    assert.true(isGrabbed(b));
  });

  test('ignores keys with Alt, Ctrl or Meta held', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const a = byTestId('a');

    for (const modifier of ['altKey', 'ctrlKey', 'metaKey']) {
      assert.true(await press(a, ' ', { [modifier]: true }));
    }
    assert.false(isGrabbed(a));

    await press(a, ' ');
    for (const modifier of ['altKey', 'ctrlKey', 'metaKey']) {
      assert.true(await press(a, 'ArrowDown', { [modifier]: true }));
      assert.true(await press(a, 'Escape', { [modifier]: true }));
    }
    assert.strictEqual(onReorder.callCount, 0);
    assert.true(isGrabbed(a));

    await press(a, 'ArrowDown');
    assert.deepEqual(onReorder.lastCall, [['b', 'a', 'c']]);
  });

  test('does nothing past either end', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });

    await press(byTestId('a'), ' ');
    await press(byTestId('a'), 'ArrowUp');
    await press(byTestId('c'), ' ');
    await press(byTestId('c'), 'ArrowDown');
    assert.strictEqual(onReorder.callCount, 0);
  });

  test('moves with left and right on the x axis', async function (assert) {
    await renderList({ axis: 'x' });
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
    await renderList({ axis: 'x', dir: 'rtl' });

    await press(byTestId('a'), ' ');
    await press(byTestId('a'), 'ArrowLeft');
    assert.deepEqual(order(), ['b', 'a', 'c']);
  });

  test('accepts every arrow on the xy axis', async function (assert) {
    await renderList({ axis: 'xy' });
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
    // Three to a row, 100px squares, as the original's mocked layout
    await renderList({
      axis: 'xy',
      initial: ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
      groupAttrStyle:
        'display: grid; grid-template-columns: repeat(3, 100px); margin: 0; padding: 0; list-style: none',
      itemAttrStyle: 'height: 100px; overflow: hidden',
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
      // Items are measured after each move, before the next key
      await nextFrame();
      await press(e, key);
      assert.strictEqual(order().join(''), expected, key);
    }

    // Dropped, the arrows move focus the same way
    await press(e, ' ');
    await nextFrame();
    await focus(e);
    // a b c
    // e d f
    // g h
    await press(e, 'ArrowUp');
    assert.strictEqual(focused(), 'a');
    await press(byTestId('a'), 'ArrowDown');
    assert.strictEqual(focused(), 'e');
    await press(e, 'ArrowDown');
    assert.strictEqual(focused(), 'g');
  });

  test('moves focus, or the grabbed item, to either end with Home and End', async function (assert) {
    const onReorder = spy();
    await renderList({ initial: ['a', 'b', 'c', 'd'], onReorder });
    const b = byTestId('b');
    await focus(b);

    assert.false(await press(b, 'End'));
    assert.strictEqual(focused(), 'd');
    await press(byTestId('d'), 'Home');
    assert.strictEqual(focused(), 'a');
    assert.strictEqual(onReorder.callCount, 0);

    await focus(b);
    await press(b, ' ');
    assert.false(await press(b, 'End'));
    assert.strictEqual(order().join(''), 'acdb');
    await press(b, 'Home');
    assert.strictEqual(order().join(''), 'bacd');
    // Already there
    await press(b, 'Home');
    assert.strictEqual(onReorder.callCount, 2);
    assert.strictEqual(focused(), 'b');
  });

  test('uses Home and End on every axis', async function (assert) {
    await renderList({ axis: 'x' });
    const a = byTestId('a');
    await focus(a);
    await press(a, ' ');
    await press(a, 'End');
    assert.strictEqual(order().join(''), 'bca');
  });

  test('ignores keys from inside the item', async function (assert) {
    const onReorder = spy();
    await renderList({ onReorder });
    const input = byTestId('a-input');

    assert.true(await press(input, ' '));
    assert.true(await press(input, 'Enter'));
    assert.false(isGrabbed(byTestId('a')));

    await press(byTestId('a'), ' ');
    assert.true(await press(input, 'ArrowDown'));
    assert.true(await press(input, 'Escape'));
    assert.strictEqual(onReorder.callCount, 0);
    assert.true(isGrabbed(byTestId('a')));
  });

  test("lets the item's onKeyDown prevent grabbing and moving", async function (assert) {
    const onReorder = spy();
    let prevent = true;
    const onKeyDown = spy(
      (event: KeyboardEvent) => prevent && event.preventDefault(),
    );
    await renderList({ onReorder, onKeyDown });
    const a = byTestId('a');

    await press(a, ' ');
    assert.strictEqual(onKeyDown.callCount, 1);
    assert.false(isGrabbed(a));

    prevent = false;
    await press(a, ' ');
    assert.true(isGrabbed(a));

    prevent = true;
    await press(a, 'ArrowDown');
    await press(a, 'Escape');
    assert.strictEqual(onReorder.callCount, 0);
    assert.true(isGrabbed(a));
  });

  test('keeps focus and the grab on the moved item', async function (assert) {
    await renderList();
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
    const onReorder = spy();
    class State {
      @tracked values = ['a', 'hidden', 'b'];
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{onReorder}}>
          <Reorder.Item @value="a" data-testid="a" />
          <Reorder.Item @value="b" data-testid="b" />
        </Reorder.Group>
      </template>,
    );

    await press(byTestId('a'), ' ');
    await press(byTestId('a'), 'ArrowDown');
    // As with drag, "a" and "b" swap slots and "hidden" keeps its own
    assert.deepEqual(onReorder.lastCall, [['b', 'hidden', 'a'], 'a']);

    // The app has since moved "hidden" too: cancelling only restores
    // the rendered items, into the slots they now hold
    s.values = ['hidden', 'b', 'a'];
    await settled();
    await press(byTestId('a'), 'Escape');
    assert.deepEqual(onReorder.lastCall, [['hidden', 'a', 'b'], 'a']);
  });

  test('cancelling keeps values added since the grab in their slots', async function (assert) {
    const onReorder = spy();
    class State {
      @tracked values = ['a', 'b', 'c'];
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.values}} @onReorder={{onReorder}}>
          {{#each s.values as |value|}}
            <Reorder.Item @value={{value}} data-testid={{value}} />
          {{/each}}
        </Reorder.Group>
      </template>,
    );

    await press(byTestId('b'), ' ');
    s.values = ['new', 'a', 'b', 'c', 'end'];
    await settled();
    await nextFrame();
    await press(byTestId('b'), 'ArrowDown');
    assert.deepEqual(onReorder.lastCall, [['new', 'a', 'c', 'b', 'end'], 'b']);

    s.values = ['new', 'a', 'c', 'b', 'end'];
    await settled();
    await press(byTestId('b'), 'Escape');
    assert.deepEqual(onReorder.lastCall, [['new', 'a', 'b', 'c', 'end'], 'b']);
  });

  test('applies whileDrag while grabbed', async function (assert) {
    const opacity = motionValue(1);
    await renderList({
      whileDrag: { opacity: 0.5 },
      transition: { type: false },
      style: { opacity },
      initial: ['a'],
    });
    const a = byTestId('a');

    await press(a, ' ');
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    await press(a, ' ');
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);

    await press(a, ' ');
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.5);

    await focus(a);
    a.blur();
    await settled();
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test("doesn't fire drag callbacks for keyboard grabs", async function (assert) {
    const onDragStart = spy();
    const onDragEnd = spy();
    await renderList({ onDragStart, onDragEnd });
    const a = byTestId('a');

    await press(a, ' ');
    await press(a, 'ArrowDown');
    await press(a, ' ');
    assert.strictEqual(onDragStart.callCount, 0);
    assert.strictEqual(onDragEnd.callCount, 0);
  });
});

/**
 * Ported from framer-motion src/components/Reorder/__tests__/index.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 *
 * The original reads the group's ReorderContext with a child calling
 * useContext. Here the same object is found through the DOM, as items find
 * it. Items are laid out for real instead of registered by hand.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { modifier } from 'ember-modifier';
import { Reorder, createRef } from 'ember-motion';
import { findBlock } from '../../../../src/-private/context.ts';
import type { ReorderGroupContext } from '../../../../src/-private/reorder/group.ts';
import { drag, nextFrame, setupFullScreenContainer, spy } from './-utils.ts';

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

/** The group's context, as a child of it would get it. */
const contextOf = (selector = '[data-capture]') =>
  findBlock<ReorderGroupContext<any>>(
    document.querySelector(selector)!,
    'reorder',
  )!.value;

const box = (x: number, y: number) => ({
  x: { min: x, max: x + 100 },
  y: { min: y, max: y + 50 },
});

const noop = () => {};

module('react | Reorder', function (hooks) {
  setupRenderingTest(hooks);

  test('Accepts union array types for values prop', async function (assert) {
    class State {
      @tracked items: number[] | string[] = ['a', 'b', 'c'];
      setItems = (items: number[] | string[]) => (this.items = items);
      /** Glint's #each takes one element type, not a union of arrays. */
      get list(): (number | string)[] {
        return this.items;
      }
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @values={{s.items}} @onReorder={{s.setItems}} @axis="y">
          {{#each s.list as |item|}}
            <Reorder.Item @value={{item}}>{{item}}</Reorder.Item>
          {{/each}}
        </Reorder.Group>
      </template>,
    );
    assert.dom('li').exists({ count: 3 });
  });

  test('Correctly hydrates ref', async function (assert) {
    const groupRef = createRef<Element>();
    const itemRef = createRef<Element>();
    const values: number[] = [];
    await render(
      <template>
        <Reorder.Group
          @as="article"
          {{groupRef}}
          @onReorder={{noop}}
          @values={{values}}
        >
          <Reorder.Item @as="main" {{itemRef}} @value={{0}} />
        </Reorder.Group>
      </template>,
    );
    assert.strictEqual(groupRef.current?.tagName, 'ARTICLE');
    assert.strictEqual(itemRef.current?.tagName, 'MAIN');
  });

  test("Calls a modifier's teardown, as a ref callback's cleanup", async function (assert) {
    const calls: string[] = [];
    const callbackRef = modifier((_element: Element, [name]: [string]) => {
      calls.push(name);
      return () => calls.push(`${name} cleanup`);
    });
    class State {
      @tracked show = true;
    }
    const s = new State();
    const values = [0];
    await render(
      <template>
        {{#if s.show}}
          <Reorder.Group
            {{callbackRef "group"}}
            @onReorder={{noop}}
            @values={{values}}
          >
            <Reorder.Item {{callbackRef "item"}} @value={{0}} />
          </Reorder.Group>
        {{/if}}
      </template>,
    );
    s.show = false;
    await settled();

    assert.deepEqual([...calls].sort(), [
      'group',
      'group cleanup',
      'item',
      'item cleanup',
    ]);
  });

  test("Doesn't keep its element once unmounted", async function (assert) {
    class State {
      @tracked show = true;
    }
    const s = new State();
    const values: unknown[] = [];
    await render(
      <template>
        {{#if s.show}}
          <Reorder.Group @onReorder={{noop}} @values={{values}}>
            <i data-capture></i>
          </Reorder.Group>
        {{/if}}
      </template>,
    );
    const context = contextOf();
    assert.true(context.groupRef.current instanceof Element);

    s.show = false;
    await settled();
    assert.strictEqual(context.groupRef.current, null);
  });

  test('Preserves unmeasured items during reorder (virtualized list support)', async function (assert) {
    const onReorder = spy();
    const values = [1, 2, 3, 4, 5];
    await render(
      <template>
        <Reorder.Group @onReorder={{onReorder}} @values={{values}} @axis="y">
          <i data-capture></i>
        </Reorder.Group>
      </template>,
    );
    const context = contextOf();

    // Register only a subset of items (simulating virtualization —
    // items 1 and 5 are offscreen and not rendered/measured)
    context.registerItem(2, {
      x: { min: 0, max: 100 },
      y: { min: 0, max: 50 },
    });
    context.registerItem(3, {
      x: { min: 0, max: 100 },
      y: { min: 50, max: 100 },
    });
    context.registerItem(4, {
      x: { min: 0, max: 100 },
      y: { min: 100, max: 150 },
    });

    // Drag item 2 past item 3: offset=30, velocity=1
    // Item 2 max=50, item 3 center=75, 50+30=80 > 75 triggers swap
    context.updateOrder(2, { x: 0, y: 30 }, { x: 0, y: 1 });

    // Should swap 2 and 3 in the FULL values array, not just measured items
    assert.deepEqual(onReorder.lastCall, [[1, 3, 2, 4, 5], 2]);
  });

  for (const axis of ['xy', undefined] as const) {
    test(`Reorders a grid across both axes with axis=${axis}`, async function (assert) {
      const onReorder = spy();
      const values = ['a', 'b', 'c', 'd'];
      await render(
        <template>
          <Reorder.Group
            @axis={{axis}}
            @onReorder={{onReorder}}
            @values={{values}}
          >
            <i data-capture></i>
          </Reorder.Group>
        </template>,
      );
      const context = contextOf();

      context.registerItem('a', {
        x: { min: 0, max: 100 },
        y: { min: 0, max: 100 },
      });
      context.registerItem('b', {
        x: { min: 100, max: 200 },
        y: { min: 0, max: 100 },
      });
      context.registerItem('c', {
        x: { min: 0, max: 100 },
        y: { min: 100, max: 200 },
      });
      context.registerItem('d', {
        x: { min: 100, max: 200 },
        y: { min: 100, max: 200 },
      });
      await settled();

      context.updateOrder('a', { x: 100, y: 100 }, { x: 1, y: 1 });
      assert.deepEqual(onReorder.lastCall, [['b', 'c', 'd', 'a'], 'a']);
    });
  }
});

module('react | Reorder | onReorder moved item', function (hooks) {
  setupRenderingTest(hooks);

  test('Passes the moved value to onReorder on a single-axis reorder', async function (assert) {
    const onReorder = spy();
    const values = ['a', 'b', 'c'];
    await render(
      <template>
        <Reorder.Group @axis="y" @values={{values}} @onReorder={{onReorder}}>
          <i data-capture></i>
        </Reorder.Group>
      </template>,
    );
    const context = contextOf();
    context.registerItem('a', box(0, 0));
    context.registerItem('b', box(0, 50));
    context.registerItem('c', box(0, 100));

    // Drag "c" up past "b"'s center
    context.updateOrder('c', { x: 0, y: -30 }, { x: 0, y: -1 });

    assert.strictEqual(onReorder.callCount, 1);
    assert.deepEqual(onReorder.lastCall, [['a', 'c', 'b'], 'c']);
  });

  test('Passes the moved value when moving between grid lines', async function (assert) {
    const onReorder = spy();
    const values = ['a', 'b', 'c', 'd'];
    await render(
      <template>
        <Reorder.Group @axis="xy" @values={{values}} @onReorder={{onReorder}}>
          <i data-capture></i>
        </Reorder.Group>
      </template>,
    );
    const context = contextOf();
    context.registerItem('a', box(0, 0));
    context.registerItem('b', box(100, 0));
    context.registerItem('c', box(0, 50));
    context.registerItem('d', box(100, 50));

    context.updateOrder('a', { x: 100, y: 50 }, { x: 1, y: 1 });
    assert.deepEqual(onReorder.lastCall, [['b', 'c', 'd', 'a'], 'a']);
  });

  test('Lets the moved index be read from the new order', async function (assert) {
    const moves: Array<[from: number, to: number]> = [];
    class State {
      @tracked items = ['a', 'b', 'c'];
      onReorder = (order: string[], moved: string) => {
        moves.push([this.items.indexOf(moved), order.indexOf(moved)]);
        this.items = order;
      };
    }
    const s = new State();
    await render(
      <template>
        <Reorder.Group @axis="y" @values={{s.items}} @onReorder={{s.onReorder}}>
          <i data-capture></i>
        </Reorder.Group>
      </template>,
    );
    const context = contextOf();
    context.registerItem('a', box(0, 0));
    context.registerItem('b', box(0, 50));
    context.registerItem('c', box(0, 100));

    context.updateOrder('a', { x: 0, y: 30 }, { x: 0, y: 1 });
    await settled();
    assert.deepEqual(moves, [[0, 1]]);
  });
});

module('react | Reorder | click after drag', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  interface Handlers {
    onReorder: ReturnType<typeof spy>;
    onGroupClick: ReturnType<typeof spy>;
    onItemClick: ReturnType<typeof spy>;
    onChildClick: ReturnType<typeof spy>;
  }

  // A pointer-generated click, which browsers fire straight after pointerup
  const click = (element: Element) =>
    element.dispatchEvent(
      new MouseEvent('click', { bubbles: true, cancelable: true, detail: 1 }),
    );

  async function setup(): Promise<Handlers> {
    const handlers: Handlers = {
      onReorder: spy(),
      onGroupClick: spy(),
      onItemClick: spy(),
      onChildClick: spy(),
    };
    class State {
      @tracked items = ['a', 'b'];
      onReorder = (newOrder: string[], moved: string) => {
        handlers.onReorder(newOrder, moved);
        this.items = newOrder;
      };
    }
    const s = new State();
    const childId = (item: string) => `${item}-child`;

    // Items 50px tall, laid out one under the other. The drags' events carry
    // their points, as MockDrag's transformPagePoint would collapse layouts.
    await render(
      <template>
        <Reorder.Group
          @values={{s.items}}
          @onReorder={{s.onReorder}}
          @axis="y"
          data-testid="group"
          style="margin: 0; padding: 0; list-style: none; width: 100px"
          {{on "click" handlers.onGroupClick}}
        >
          {{#each s.items as |item|}}
            <Reorder.Item
              @value={{item}}
              data-testid={{item}}
              style="height: 50px"
              {{on "click" handlers.onItemClick}}
            >
              <button
                type="button"
                data-testid={{childId item}}
                {{on "click" handlers.onChildClick}}
              ></button>
            </Reorder.Item>
          {{/each}}
        </Reorder.Group>
      </template>,
    );
    await nextFrame();

    return handlers;
  }

  /**
   * A pan's first move has no velocity yet (it's measured from earlier
   * moves), and reordering goes by the drag's direction, so move twice.
   */
  async function reorderDrag(element: Element, trigger?: Element) {
    const pointer = await drag(element, trigger).to(0, 10);
    await pointer.to(0, 100);
    pointer.end();
  }

  for (const target of ['a', 'a-child', 'group']) {
    test(`doesn't click ${target} on the release that ends a reordering drag`, async function (assert) {
      const { onReorder, ...clicks } = await setup();

      // Press where the click will land, so it's a child of the press
      const trigger = target === 'group' ? undefined : byTestId(target);
      await reorderDrag(byTestId('a'), trigger);
      assert.deepEqual(onReorder.lastCall, [['b', 'a'], 'a']);

      click(byTestId(target));
      assert.strictEqual(clicks.onItemClick.callCount, 0);
      assert.strictEqual(clicks.onChildClick.callCount, 0);
      assert.strictEqual(clicks.onGroupClick.callCount, 0);
      await nextFrame();
    });
  }

  test("clicks after a drag that doesn't reorder", async function (assert) {
    const { onReorder, onItemClick, onGroupClick } = await setup();

    const pointer = await drag(byTestId('a')).to(100, 0);
    pointer.end();
    assert.strictEqual(onReorder.callCount, 0);

    click(byTestId('a'));
    assert.strictEqual(onItemClick.callCount, 1);
    assert.strictEqual(onGroupClick.callCount, 1);
  });

  test('clicks as normal once the drag has ended', async function (assert) {
    const { onItemClick } = await setup();

    await reorderDrag(byTestId('a'));
    await nextFrame();

    click(byTestId('a'));
    assert.strictEqual(onItemClick.callCount, 1);
  });

  test('clicks as normal on the next press', async function (assert) {
    const { onItemClick } = await setup();

    await reorderDrag(byTestId('a'));
    drag(byTestId('b')).end();

    click(byTestId('b'));
    assert.strictEqual(onItemClick.callCount, 1);
    await nextFrame();
  });

  test('fires clicks with no pointer press behind them', async function (assert) {
    const { onChildClick } = await setup();

    await reorderDrag(byTestId('a'));

    // e.g. Enter on a focused button
    byTestId('a-child').click();
    assert.strictEqual(onChildClick.callCount, 1);
    await nextFrame();
  });
});

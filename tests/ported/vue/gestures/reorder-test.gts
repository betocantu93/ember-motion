/**
 * Ported from motion-v src/components/reorder/__tests__/click-after-drag.test.tsx
 * and initial-inheritance.test.tsx (MIT, Copyright (c) 2024 Rick Huang).
 *
 * Items are laid out for real (100px wide, 50px tall, stacked) rather than
 * registered with the same mocked layouts.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import { Motion, Reorder } from 'ember-motion';
import { setupFullScreenContainer } from '../../react/gestures/-utils.ts';
import {
  delay,
  nextFrames,
  pointerDown,
  pointerMove,
  pointerUp,
} from './-utils.ts';
import { byTestId, spy, type Spy } from './-reorder-helpers.gts';

/**
 * framer-motion #2682: the pointer release that ends a reordering drag must
 * not fire a click on the item under it.
 */
module('vue | Reorder | click after drag', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);
  hooks.afterEach(() => pointerUp(0, 0));

  interface Handlers {
    onUpdateValues: Spy;
    onGroupClick: Spy;
    onItemClick: Spy;
    onChildClick: Spy;
  }

  async function setup(): Promise<Handlers> {
    const handlers: Handlers = {
      onUpdateValues: spy(),
      onGroupClick: spy(),
      onItemClick: spy(),
      onChildClick: spy(),
    };
    class State {
      @tracked items = ['a', 'b'];
      onReorder = (newOrder: string[], moved: string) => {
        handlers.onUpdateValues(newOrder, moved);
        this.items = newOrder;
      };
    }
    const s = new State();
    const childId = (item: string) => `${item}-child`;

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
    await nextFrames(1);

    return handlers;
  }

  async function reorderDrag(element: Element) {
    pointerDown(element, 50, 25);
    pointerMove(50, 40);
    await nextFrames(2);
    pointerMove(50, 100);
    await nextFrames(2);
    pointerUp(50, 100);
  }

  // A pointer-generated click, which browsers fire straight after pointerup
  const click = (element: Element) =>
    element.dispatchEvent(
      new MouseEvent('click', { bubbles: true, cancelable: true, detail: 1 }),
    );

  for (const target of ['a', 'a-child']) {
    test(`doesn't click ${target} on the release that ends a reordering drag`, async function (assert) {
      const { onUpdateValues, onGroupClick, onItemClick, onChildClick } =
        await setup();

      // Press where the click will land, so it's a descendant of the press
      await reorderDrag(byTestId(target));
      assert.deepEqual(onUpdateValues.lastCall(), [['b', 'a'], 'a']);

      click(byTestId(target));
      assert.strictEqual(onItemClick.calls.length, 0);
      assert.strictEqual(onChildClick.calls.length, 0);
      assert.strictEqual(onGroupClick.calls.length, 0);
      await nextFrames(1);
    });
  }

  test("clicks after a drag that doesn't reorder", async function (assert) {
    const { onUpdateValues, onItemClick, onGroupClick } = await setup();

    pointerDown(byTestId('a'), 50, 25);
    pointerMove(150, 25);
    await nextFrames(2);
    pointerUp(150, 25);
    assert.strictEqual(onUpdateValues.calls.length, 0);

    click(byTestId('a'));
    assert.strictEqual(onItemClick.calls.length, 1);
    assert.strictEqual(onGroupClick.calls.length, 1);
  });

  test('clicks as normal once the drag has ended', async function (assert) {
    const { onItemClick } = await setup();

    await reorderDrag(byTestId('a'));
    await nextFrames(1);

    click(byTestId('a'));
    assert.strictEqual(onItemClick.calls.length, 1);
  });

  test('clicks as normal on the next press', async function (assert) {
    const { onItemClick } = await setup();

    await reorderDrag(byTestId('a'));
    pointerDown(byTestId('b'), 50, 75);
    pointerUp(50, 75);

    click(byTestId('b'));
    assert.strictEqual(onItemClick.calls.length, 1);
    await nextFrames(1);
  });

  test('fires clicks with no pointer press behind them', async function (assert) {
    const { onChildClick } = await setup();

    await reorderDrag(byTestId('a'));

    // e.g. Enter on a focused button
    byTestId('a-child').click();
    assert.strictEqual(onChildClick.calls.length, 1);
    await nextFrames(1);
  });
});

/**
 * motion-v #276: Reorder.Group passed its absent boolean props on as
 * `false`, most visibly `initial: false`, so items with only `variants`
 * skipped their inherited initial animation.
 */
module('vue | Reorder | prop defaults (#276)', function (hooks) {
  setupRenderingTest(hooks);

  test('items with only variants inherit initial and play the initial animation', async function (assert) {
    const parentVariants = { hidden: {}, visible: {} };
    const itemVariants = {
      hidden: { opacity: 0 },
      visible: { opacity: 1, transition: { duration: 1 } },
    };
    const items = [1, 2, 3];
    const itemId = (item: number) => `reorder-item-${item}`;
    const noop = () => {};

    await render(
      <template>
        <Motion
          @initial="hidden"
          @animate="visible"
          @variants={{parentVariants}}
        >
          <Reorder.Group @values={{items}} @onReorder={{noop}}>
            {{#each items as |item|}}
              <Reorder.Item
                @value={{item}}
                @variants={{itemVariants}}
                data-testid={{itemId item}}
              >
                Item
                {{item}}
              </Reorder.Item>
            {{/each}}
          </Reorder.Group>
        </Motion>
      </template>,
    );

    // First render resolves from the inherited `hidden` variant
    const item = byTestId('reorder-item-1');
    assert.true(
      item.getAttribute('style')?.includes('opacity: 0'),
      item.getAttribute('style') ?? '',
    );

    // The initial animation runs towards the inherited `visible` variant
    await delay(100);
    // Opacity runs as a native animation, which shows in the computed style
    const midOpacity = Number.parseFloat(getComputedStyle(item).opacity);
    assert.true(midOpacity > 0, `${midOpacity}`);
    assert.true(midOpacity < 1, `${midOpacity}`);
  });
});

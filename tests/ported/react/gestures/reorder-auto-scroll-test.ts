/**
 * Ported from framer-motion src/components/Reorder/utils/__tests__/auto-scroll.test.ts
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 *
 * The page-scrolling tests stub the body's box and `window.scrollBy` as the
 * original does. The nested container tests use real scrolling elements,
 * fixed at the viewport's top left, instead of mocked ones.
 */
import { module, test } from 'qunit';
import { frameData } from 'motion-dom';
import {
  autoScrollIfNeeded,
  resetAutoScrollState,
} from '../../../../src/-private/reorder/auto-scroll.ts';

type ScrollCall = [{ top: number }];

module('react | Reorder | autoScrollIfNeeded', function (hooks) {
  let group: HTMLElement;
  let calls: ScrollCall[];
  const originalScrollBy = window.scrollBy;

  hooks.beforeEach(function () {
    group = document.createElement('ul');
    document.body.appendChild(group);
    // A page-scrolling document with a 2000px tall body
    (
      document.body as unknown as { getBoundingClientRect: () => DOMRect }
    ).getBoundingClientRect = () =>
      ({ top: 0, left: 0, bottom: 2000, right: 1024 }) as DOMRect;
    Object.defineProperty(document.body, 'scrollHeight', {
      value: 2000,
      configurable: true,
    });
    calls = [];
    window.scrollBy = ((options: { top: number }) =>
      calls.push([options])) as never;
    // autoScrollIfNeeded runs from onDrag, inside a frame. Default to 60fps.
    frameData.delta = 1000 / 60;
  });

  hooks.afterEach(function () {
    resetAutoScrollState();
    group.remove();
    delete (document.body as unknown as Record<string, unknown>)
      .getBoundingClientRect;
    delete (document.body as unknown as Record<string, unknown>).scrollHeight;
    window.scrollBy = originalScrollBy;
  });

  const lastScroll = () => calls[calls.length - 1]![0].top;
  /** A page point `distance` px above the bottom of the viewport. */
  const fromBottom = (distance: number) =>
    window.scrollY + window.innerHeight - distance;
  const close = (a: number, b: number) => Math.abs(a - b) < 0.005;

  test('scrolls faster the closer the pointer is to the edge', function (assert) {
    autoScrollIfNeeded(group, fromBottom(25), 'y', 1);
    assert.true(close(lastScroll(), 6.25), `${lastScroll()}`);

    autoScrollIfNeeded(group, fromBottom(2), 'y', 1);
    assert.true(close(lastScroll(), 23.04), `${lastScroll()}`);
  });

  test('never scrolls past maxSpeed when the pointer is beyond the end edge', function (assert) {
    autoScrollIfNeeded(group, fromBottom(-100), 'y', 1);
    assert.strictEqual(lastScroll(), 25);
  });

  test('never scrolls past maxSpeed when the pointer is beyond the start edge', function (assert) {
    const descriptor = Object.getOwnPropertyDescriptor(window, 'scrollY')!;
    Object.defineProperty(window, 'scrollY', {
      value: 500,
      configurable: true,
    });
    try {
      // Page point 400 is 100px above the top of the viewport
      autoScrollIfNeeded(group, 400, 'y', -1);
      assert.strictEqual(lastScroll(), -25);
    } finally {
      Object.defineProperty(window, 'scrollY', descriptor);
    }
  });

  /**
   * Simulate holding the pointer 10px above the bottom edge for one second
   * at the given frame rate, returning the total distance scrolled.
   */
  const scrollForOneSecond = (fps: number) => {
    resetAutoScrollState();
    calls = [];
    frameData.delta = 1000 / fps;
    for (let i = 0; i < fps; i++) {
      autoScrollIfNeeded(group, fromBottom(10), 'y', 1);
    }
    return calls.reduce((sum, [{ top }]) => sum + top, 0);
  };

  test("scroll speed is independent of the display's refresh rate", function (assert) {
    const at60 = scrollForOneSecond(60);
    assert.true(close(at60, 960), `${at60}`);
    assert.true(close(scrollForOneSecond(120), at60));
    assert.true(close(scrollForOneSecond(30), at60));
    assert.true(close(scrollForOneSecond(240), at60));
  });

  test("an extra mid-frame update doesn't scroll the frame's distance twice", function (assert) {
    // A synchronous projection flush runs onDrag again a few ms into the
    // frame, and the following frame's delta is the remainder.
    frameData.delta = 4;
    autoScrollIfNeeded(group, fromBottom(-100), 'y', 1);
    frameData.delta = 1000 / 60 - 4;
    autoScrollIfNeeded(group, fromBottom(-100), 'y', 1);

    const total = calls.reduce((sum, [{ top }]) => sum + top, 0);
    assert.true(close(total, 25), `${total}`);
  });
});

/**
 * A 300x300 box at the viewport's top left, that scrolls on the given axes.
 * Without scrollbars, which would take up room the mocked boxes don't have.
 */
function container(scrolls?: 'x' | 'y', fixed = false) {
  const element = document.createElement('div');
  element.style.cssText = `${fixed ? 'position: fixed; left: 0; top: 0; z-index: 1000;' : ''}
    flex: none; width: 300px; height: 300px; overflow: auto; scrollbar-width: none; overflow-anchor: none;`;
  const content = document.createElement('div');
  content.style.cssText = `width: ${scrolls === 'x' ? 600 : 300}px; height: ${
    scrolls === 'y' ? 600 : 300
  }px; position: relative`;
  element.appendChild(content);
  return { element, content };
}

module(
  'react | Reorder | autoScrollIfNeeded in nested scroll containers',
  function (hooks) {
    const created: Element[] = [];
    hooks.afterEach(function () {
      resetAutoScrollState();
      created.splice(0).forEach((element) => element.remove());
    });

    /**
     * A board that scrolls horizontally, around a column that scrolls
     * vertically.
     */
    function board() {
      const outer = container('x', true);
      outer.content.style.display = 'flex';
      const column = container('y');
      const group = document.createElement('ul');
      group.style.margin = '0';
      outer.content.appendChild(column.element);
      column.content.appendChild(group);
      document.body.appendChild(outer.element);
      created.push(outer.element);
      frameData.delta = 1000 / 60;
      return {
        outer: outer.element,
        column: column.element,
        group,
        outerContent: outer.content,
      };
    }

    test('scrolls the nearest ancestor that can scroll on the axis', function (assert) {
      const { outer, column, group } = board();

      autoScrollIfNeeded(group, window.scrollX + 290, 'x', 1);
      assert.true(outer.scrollLeft > 0, `outer.scrollLeft ${outer.scrollLeft}`);
      assert.strictEqual(column.scrollLeft, 0);

      autoScrollIfNeeded(group, window.scrollY + 290, 'y', 1);
      assert.true(column.scrollTop > 0, `column.scrollTop ${column.scrollTop}`);
      assert.strictEqual(outer.scrollTop, 0);
    });

    test('forgets every container it scrolled once the drag ends', function (assert) {
      const { column, group, outerContent } = board();
      const next = container('y');
      const nextGroup = document.createElement('ul');
      nextGroup.style.margin = '0';
      next.content.appendChild(nextGroup);
      outerContent.appendChild(next.element);

      // Scroll a column, then carry on in the next one
      autoScrollIfNeeded(group, window.scrollY + 290, 'y', 1);
      autoScrollIfNeeded(nextGroup, window.scrollY + 100, 'y', 1);
      resetAutoScrollState();

      // The next drag starts by its end, moving away from it
      const scrolled = column.scrollTop;
      autoScrollIfNeeded(group, window.scrollY + 290, 'y', -1);
      assert.strictEqual(column.scrollTop, scrolled);
    });
  },
);

module(
  'react | Reorder | autoScrollIfNeeded on both axes of one container',
  function (hooks) {
    const created: Element[] = [];
    hooks.afterEach(function () {
      resetAutoScrollState();
      created.splice(0).forEach((element) => element.remove());
    });

    /**
     * A Reorder.Board scrolls on x then y each frame. Here both find the
     * same 300x300 container, which scrolls on both.
     */
    function setup() {
      const { element, content } = container(undefined, true);
      content.style.width = '600px';
      content.style.height = '600px';
      const group = document.createElement('ul');
      group.style.margin = '0';
      content.appendChild(group);
      document.body.appendChild(element);
      created.push(element);
      frameData.delta = 1000 / 60;

      const onDrag = (y: number, velocityY: number) => {
        autoScrollIfNeeded(group, window.scrollX + 150, 'x', 0);
        autoScrollIfNeeded(group, window.scrollY + y, 'y', velocityY);
      };
      return { element, content, onDrag };
    }

    test('keeps scrolling while the pointer is held at an edge', function (assert) {
      const { element, onDrag } = setup();
      onDrag(290, 1);
      const scrolled = element.scrollTop;
      assert.true(scrolled > 0, `${scrolled}`);

      onDrag(290, 0);
      assert.true(element.scrollTop > scrolled, `${element.scrollTop}`);
    });

    test('stops at the scroll limit from when it started scrolling', function (assert) {
      const { element, content, onDrag } = setup();
      for (let i = 0; i < 100; i++) {
        onDrag(299, 1);
        // The dragged item, moved on by the scroll, grows the content
        content.style.height = `${600 + element.scrollTop}px`;
      }
      assert.true(element.scrollTop < 300 + 25, `${element.scrollTop}`);
      assert.true(element.scrollTop >= 300, `${element.scrollTop}`);
    });
  },
);

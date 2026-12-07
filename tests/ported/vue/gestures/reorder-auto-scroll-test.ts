/**
 * Ported from motion-v src/components/reorder/__tests__/auto-scroll.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 *
 * Like the original, these stub boxes and scroll sizes on the elements
 * themselves (and the body and window, restored after each test).
 */
import { module, test } from 'qunit';
import { frameData } from 'motion-dom';
import {
  autoScrollIfNeeded,
  resetAutoScrollState,
} from '../../../../src/-private/reorder/auto-scroll.ts';

const close = (a: number | undefined, b: number) =>
  a !== undefined && Math.abs(a - b) < 0.005;

/** Instance properties these tests stub, removed to restore the originals. */
const bodyStubs = [
  'getBoundingClientRect',
  'scrollHeight',
  'scrollWidth',
  'clientHeight',
  'clientWidth',
];
const windowDescriptors = {
  scrollX: Object.getOwnPropertyDescriptor(window, 'scrollX'),
  scrollY: Object.getOwnPropertyDescriptor(window, 'scrollY'),
  scrollBy: Object.getOwnPropertyDescriptor(window, 'scrollBy'),
};
const created: Element[] = [];
const track = <E extends Element>(element: E) => (
  created.push(element),
  element
);

function restore() {
  resetAutoScrollState();
  created.splice(0).forEach((element) => element.remove());
  for (const key of bodyStubs)
    delete (document.body as unknown as Record<string, unknown>)[key];
  for (const [key, descriptor] of Object.entries(windowDescriptors)) {
    if (descriptor) Object.defineProperty(window, key, descriptor);
    else delete (window as unknown as Record<string, unknown>)[key];
  }
}

function mockRect(
  element: Element,
  rect: { top: number; bottom: number; left: number; right: number },
) {
  element.getBoundingClientRect = () =>
    ({
      width: rect.right - rect.left,
      height: rect.bottom - rect.top,
      x: rect.left,
      y: rect.top,
      ...rect,
      toJSON: () => ({}),
    }) as DOMRect;
}

function mockScrollProps(
  element: Element,
  props: {
    scrollHeight?: number;
    scrollWidth?: number;
    clientHeight?: number;
    clientWidth?: number;
    scrollTop?: number;
    scrollLeft?: number;
  },
) {
  for (const [key, value] of Object.entries(props)) {
    Object.defineProperty(element, key, {
      value,
      writable: true,
      configurable: true,
    });
  }
}

function setWindowScroll(x: number, y: number) {
  Object.defineProperty(window, 'scrollX', { value: x, configurable: true });
  Object.defineProperty(window, 'scrollY', { value: y, configurable: true });
}

module('vue | Reorder | autoScrollIfNeeded', function (hooks) {
  let scrollByCalls: Record<string, number>[] = [];

  hooks.beforeEach(() => {
    frameData.delta = 1000 / 60;
    scrollByCalls = [];
    const scrollBy = (options: Record<string, number>) =>
      void scrollByCalls.push(options);
    Object.defineProperty(window, 'scrollBy', {
      value: scrollBy,
      configurable: true,
      writable: true,
    });
    setWindowScroll(0, 0);
  });

  hooks.afterEach(() => {
    restore();
  });

  function createScrollableContainer() {
    const container = document.createElement('div');
    container.style.overflowY = 'auto';
    const group = document.createElement('ul');
    container.appendChild(group);
    document.body.appendChild(track(container));
    mockRect(container, { top: 0, bottom: 500, left: 0, right: 200 });
    mockScrollProps(container, {
      scrollHeight: 1000,
      clientHeight: 500,
      scrollTop: 0,
      scrollLeft: 0,
    });
    return { container, group };
  }

  test('scrolls a scrollable container when dragging near its bottom edge', function (assert) {
    const { container, group } = createScrollableContainer();

    autoScrollIfNeeded(group, 480, 'y', 5);

    // intensity = 1 - 20/50 = 0.6, amount = 25 * 0.36 = 9
    assert.true(
      Math.abs(container.scrollTop - 9) < 0.005,
      `${container.scrollTop}`,
    );
    assert.strictEqual(scrollByCalls.length, 0);
  });

  test('does not start scrolling when velocity points away from the edge', function (assert) {
    const { container, group } = createScrollableContainer();

    autoScrollIfNeeded(group, 480, 'y', -5);

    assert.strictEqual(container.scrollTop, 0);
  });

  test('does not scroll outside the threshold zone', function (assert) {
    const { container, group } = createScrollableContainer();

    autoScrollIfNeeded(group, 250, 'y', 5);

    assert.strictEqual(container.scrollTop, 0);
  });

  test('stops scrolling at the initially recorded scroll limit', function (assert) {
    const { container, group } = createScrollableContainer();
    // Already scrolled to the limit recorded on first activation (1000 - 500)
    container.scrollTop = 500;

    autoScrollIfNeeded(group, 480, 'y', 5);

    assert.strictEqual(container.scrollTop, 500);
  });

  test('keeps scrolling an active edge regardless of velocity until reset', function (assert) {
    const { container, group } = createScrollableContainer();

    autoScrollIfNeeded(group, 480, 'y', 5);
    const afterFirst = container.scrollTop;
    // Edge is active: velocity no longer gates scrolling
    autoScrollIfNeeded(group, 480, 'y', 0);
    assert.true(container.scrollTop > afterFirst, `${container.scrollTop}`);

    // After reset, the velocity gate applies again
    resetAutoScrollState();
    const afterReset = container.scrollTop;
    autoScrollIfNeeded(group, 480, 'y', 0);
    assert.strictEqual(container.scrollTop, afterReset);
  });

  test('caps scroll speed when the pointer passes either edge', function (assert) {
    const { container, group } = createScrollableContainer();

    autoScrollIfNeeded(group, 600, 'y', 5);
    assert.strictEqual(container.scrollTop, 25);

    container.scrollTop = 25;
    autoScrollIfNeeded(group, -100, 'y', -5);
    assert.strictEqual(container.scrollTop, 0);
  });

  test('keeps scroll distance stable across frame rates', function (assert) {
    const { container, group } = createScrollableContainer();
    mockScrollProps(container, { scrollHeight: 100_000 });

    function scrollForOneSecond(fps: number) {
      resetAutoScrollState();
      container.scrollTop = 0;
      frameData.delta = 1000 / fps;
      for (let i = 0; i < fps; i++) autoScrollIfNeeded(group, 490, 'y', 5);
      return container.scrollTop;
    }

    const at60 = scrollForOneSecond(60);
    assert.true(Math.abs(at60 - 960) < 0.005, `${at60}`);
    assert.true(
      Math.abs(scrollForOneSecond(120) - at60) < 0.005,
      `${scrollForOneSecond(120)}`,
    );
    assert.true(
      Math.abs(scrollForOneSecond(30) - at60) < 0.005,
      `${scrollForOneSecond(30)}`,
    );
    assert.true(
      Math.abs(scrollForOneSecond(240) - at60) < 0.005,
      `${scrollForOneSecond(240)}`,
    );
  });

  test('does not double the frame distance across mid-frame updates', function (assert) {
    const { container, group } = createScrollableContainer();

    frameData.delta = 4;
    autoScrollIfNeeded(group, 600, 'y', 5);
    frameData.delta = 1000 / 60 - 4;
    autoScrollIfNeeded(group, 600, 'y', 5);

    assert.true(
      Math.abs(container.scrollTop - 25) < 0.005,
      `${container.scrollTop}`,
    );
  });

  module('document scroll', function (hooks) {
    function createPageGroup() {
      const group = document.createElement('ul');
      document.body.appendChild(track(group));
      mockRect(document.body, { top: 0, bottom: 768, left: 0, right: 1024 });
      mockScrollProps(document.body, { scrollHeight: 2000, clientHeight: 768 });
      return group;
    }

    test('scrolls the page when no scrollable ancestor exists', function (assert) {
      const group = createPageGroup();

      autoScrollIfNeeded(group, 740, 'y', 5);

      // intensity = 1 - 28/50 = 0.44, amount = 25 * 0.1936 = 4.84
      assert.true(
        close(scrollByCalls.at(-1)?.top, 4.84),
        JSON.stringify(scrollByCalls),
      );
    });

    test('converts page coordinates to viewport coordinates', function (assert) {
      const group = createPageGroup();
      setWindowScroll(0, 300);

      // Page position 1040 is viewport position 740 — the same edge zone as
      // the previous test, so the scroll amount must match it exactly
      autoScrollIfNeeded(group, 1040, 'y', 5);

      assert.true(
        close(scrollByCalls.at(-1)?.top, 4.84),
        JSON.stringify(scrollByCalls),
      );
    });

    test('scrolls the page horizontally', function (assert) {
      const group = createPageGroup();
      mockRect(document.body, { top: 0, bottom: 768, left: 0, right: 1024 });
      mockScrollProps(document.body, { scrollWidth: 3000, clientWidth: 1024 });

      autoScrollIfNeeded(group, 990, 'x', 5);

      // intensity = 1 - 34/50 = 0.32, amount = 25 * 0.1024 = 2.56
      assert.true(
        close(scrollByCalls.at(-1)?.left, 2.56),
        JSON.stringify(scrollByCalls),
      );
    });
  });
});

module(
  'vue | Reorder | autoScrollIfNeeded in nested scroll containers',
  function (hooks) {
    hooks.afterEach(() => {
      restore();
    });

    function container(scrolls?: 'x' | 'y') {
      const element = document.createElement('div');
      // JSDOM doesn't expand the overflow shorthand
      element.style.overflowX = 'auto';
      element.style.overflowY = 'auto';
      mockRect(element, { top: 0, bottom: 300, left: 0, right: 300 });
      mockScrollProps(element, {
        clientWidth: 300,
        clientHeight: 300,
        scrollWidth: scrolls === 'x' ? 600 : 300,
        scrollHeight: scrolls === 'y' ? 600 : 300,
        scrollLeft: 0,
        scrollTop: 0,
      });
      return element;
    }

    /**
     * An outer container that scrolls horizontally, around a column that
     * scrolls vertically. A browser computes the column's overflow-x as
     * auto too, though it has no content to scroll on that axis.
     */
    function nestedContainers() {
      const outer = container('x');
      const column = container('y');
      const group = document.createElement('ul');
      outer.appendChild(column);
      column.appendChild(group);
      document.body.appendChild(track(outer));
      frameData.delta = 1000 / 60;
      return { outer, column, group };
    }

    test('scrolls the nearest ancestor that can scroll on the axis', function (assert) {
      const { outer, column, group } = nestedContainers();

      autoScrollIfNeeded(group, 290, 'x', 1);
      assert.true(outer.scrollLeft > 0, `${outer.scrollLeft}`);
      assert.strictEqual(column.scrollLeft, 0);

      autoScrollIfNeeded(group, 290, 'y', 1);
      assert.true(column.scrollTop > 0, `${column.scrollTop}`);
      assert.strictEqual(outer.scrollTop, 0);
    });

    test('forgets every container it scrolled once the drag ends', function (assert) {
      const { outer, column, group } = nestedContainers();
      const next = container('y');
      const nextGroup = document.createElement('ul');
      next.appendChild(nextGroup);
      outer.appendChild(next);

      autoScrollIfNeeded(group, 290, 'y', 1);
      autoScrollIfNeeded(nextGroup, 100, 'y', 1);
      resetAutoScrollState();

      // The next drag starts by its end, moving away from it
      const scrolled = column.scrollTop;
      autoScrollIfNeeded(group, 290, 'y', -1);
      assert.strictEqual(column.scrollTop, scrolled);
    });
  },
);

module(
  'vue | Reorder | autoScrollIfNeeded on both axes of one container',
  function (hooks) {
    hooks.afterEach(() => {
      restore();
    });

    function setup() {
      const element = document.createElement('div');
      element.style.overflowX = 'auto';
      element.style.overflowY = 'auto';
      mockRect(element, { top: 0, bottom: 300, left: 0, right: 300 });
      const size = { scrollHeight: 600 };
      const scroll = { left: 0, top: 0 };
      Object.defineProperties(element, {
        clientWidth: { value: 300 },
        clientHeight: { value: 300 },
        scrollWidth: { value: 600 },
        scrollHeight: { get: () => size.scrollHeight },
        scrollLeft: {
          get: () => scroll.left,
          set: (value) => (scroll.left = value),
        },
        scrollTop: {
          get: () => scroll.top,
          set: (value) => (scroll.top = value),
        },
      });
      const group = document.createElement('ul');
      element.appendChild(group);
      document.body.appendChild(track(element));
      frameData.delta = 1000 / 60;

      const onDrag = (y: number, velocityY: number) => {
        autoScrollIfNeeded(group, 150, 'x', 0);
        autoScrollIfNeeded(group, y, 'y', velocityY);
      };
      return { element, size, onDrag };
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
      const { element, size, onDrag } = setup();
      for (let i = 0; i < 100; i++) {
        onDrag(299, 1);
        // The dragged item, moved on by the scroll, grows the content
        size.scrollHeight = 600 + element.scrollTop;
      }
      assert.true(element.scrollTop < 300 + 25, `${element.scrollTop}`);
    });
  },
);

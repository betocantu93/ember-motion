/**
 * Ported from motion-v src/features/gestures/drag/__tests__/drag-sync.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 *
 * The original stubs getBoundingClientRect per test id; here the boxes are
 * laid out for real with the same sizes, in a full-screen test container.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import {
  AnimatePresence,
  Motion,
  createRef,
  useDragControls,
  type DragControls,
} from 'ember-motion';
import { rootProjectionNode, visualElementStore } from 'motion-dom';
import { setupFullScreenContainer } from '../../react/gestures/-utils.ts';
import { nextFrames, pointerDown, pointerMove, pointerUp } from './-utils.ts';

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

function getDragControls(el: Element) {
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  return (visualElementStore.get(el)!.features as any).drag.controls;
}

// The original's mock event defaults to a primary mouse pointer.
const downEvent = () =>
  new PointerEvent('pointerdown', {
    clientX: 0,
    clientY: 0,
    button: 0,
    isPrimary: true,
    pointerType: 'mouse',
  });

const spy = () => {
  const calls: unknown[][] = [];
  const fn = (...args: unknown[]) => void calls.push(args);
  return Object.assign(fn, { calls });
};

module('vue | gestures | drag sync', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);
  hooks.afterEach(() => pointerUp(0, 0));

  /* text input guard */

  test('does not start a drag from a text input child', async function (assert) {
    await render(
      <template>
        <Motion data-testid="box" @drag={{true}} @dragMomentum={{false}}>
          <input data-testid="field" />
        </Motion>
      </template>,
    );
    const box = byTestId('box');

    pointerDown(byTestId('field'), 0, 0);
    pointerMove(100, 0);
    await nextFrames(2);

    assert.strictEqual(box.style.transform, '');
  });

  /* shared drag lock with motion-dom */

  test('suppresses hover on other elements while dragging', async function (assert) {
    const onHoverStart = spy();
    await render(
      <template>
        <div>
          <Motion
            data-testid="dragger"
            @drag={{true}}
            @dragMomentum={{false}}
          />
          <Motion
            data-testid="hoverable"
            @whileHover={{hash scale=1.1}}
            @onHoverStart={{onHoverStart}}
          />
        </div>
      </template>,
    );
    const dragger = byTestId('dragger');

    pointerDown(dragger, 0, 0);
    pointerMove(100, 0);
    await nextFrames(2);
    assert.true(
      dragger.style.transform.includes('100px'),
      dragger.style.transform,
    );

    byTestId('hoverable').dispatchEvent(
      new PointerEvent('pointerenter', { pointerType: 'mouse' }),
    );
    await nextFrames(2);
    assert.strictEqual(onHoverStart.calls.length, 0);
  });

  /* exiting element */

  test('does not start a drag while the element is exiting', async function (assert) {
    class State {
      @tracked show = true;
    }
    const s = new State();
    await render(
      <template>
        <AnimatePresence>
          {{#if s.show}}
            <Motion
              data-testid="box"
              @drag={{true}}
              @dragMomentum={{false}}
              @exit={{hash opacity=0}}
              @transition={{hash duration=10}}
            />
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    const box = byTestId('box');

    s.show = false;
    await settled();
    await nextFrames(2);

    // A real 10s exit keeps the element in the DOM, mid-exit.
    assert.true(box.isConnected);
    pointerDown(box, 0, 0);
    pointerMove(100, 0);
    await nextFrames(2);

    assert.strictEqual(box.style.transform, '');
  });

  /* dragControls prop swap */

  test('resubscribes when the dragControls prop changes', async function (assert) {
    const controlsA = useDragControls();
    const controlsB = useDragControls();
    class State {
      @tracked controls: DragControls = controlsA;
    }
    const s = new State();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragListener={{false}}
          @dragControls={{s.controls}}
          @dragMomentum={{false}}
        />
      </template>,
    );
    const box = byTestId('box');

    s.controls = controlsB;
    await settled();

    controlsB.start(downEvent());
    pointerMove(100, 0);
    await nextFrames(2);

    assert.true(box.style.transform.includes('100px'), box.style.transform);
  });

  /* DragControls public API */

  const startDrag = (
    controls: DragControls,
    options?: Record<string, unknown>,
  ) => controls.start(downEvent(), options);

  test('cancel() ends the drag without momentum or onDragEnd', async function (assert) {
    const onDragEnd = spy();
    const controls = useDragControls();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragListener={{false}}
          @dragControls={{controls}}
          @dragMomentum={{false}}
          @onDragEnd={{onDragEnd}}
        />
      </template>,
    );
    const box = byTestId('box');

    startDrag(controls);
    pointerMove(50, 0);
    await nextFrames(2);
    assert.true(box.style.transform.includes('50px'), box.style.transform);

    controls.cancel();
    pointerMove(100, 0);
    await nextFrames(2);

    assert.true(box.style.transform.includes('50px'), box.style.transform);
    assert.strictEqual(onDragEnd.calls.length, 0);
  });

  test('stop() ends the drag and fires onDragEnd without pointer arguments', async function (assert) {
    const onDragEnd = spy();
    const controls = useDragControls();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragListener={{false}}
          @dragControls={{controls}}
          @dragMomentum={{false}}
          @onDragEnd={{onDragEnd}}
        />
      </template>,
    );
    const box = byTestId('box');

    startDrag(controls);
    pointerMove(50, 0);
    await nextFrames(2);
    assert.true(box.style.transform.includes('50px'), box.style.transform);

    controls.stop();
    await nextFrames(2);
    pointerMove(100, 0);
    await nextFrames(2);

    assert.strictEqual(onDragEnd.calls.length, 1);
    assert.true(box.style.transform.includes('50px'), box.style.transform);
  });

  test('respects distanceThreshold before starting the drag', async function (assert) {
    const controls = useDragControls();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragListener={{false}}
          @dragControls={{controls}}
          @dragMomentum={{false}}
        />
      </template>,
    );
    const box = byTestId('box');

    startDrag(controls, { distanceThreshold: 50 });
    pointerMove(10, 0);
    await nextFrames(2);
    assert.strictEqual(box.style.transform, '');

    pointerMove(60, 0);
    await nextFrames(2);
    assert.true(box.style.transform.includes('60px'), box.style.transform);
  });

  test('dragSnapToOrigin="x" snaps only x back and leaves y', async function (assert) {
    const controls = useDragControls();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragListener={{false}}
          @dragControls={{controls}}
          @dragMomentum={{false}}
          @dragSnapToOrigin="x"
        />
      </template>,
    );
    const box = byTestId('box');

    startDrag(controls);
    pointerMove(100, 80);
    await nextFrames(2);
    assert.true(box.style.transform.includes('100px'), box.style.transform);

    pointerUp(100, 80);
    await nextFrames(10);

    assert.false(box.style.transform.includes('100px'), box.style.transform);
    assert.true(box.style.transform.includes('80px'), box.style.transform);
  });

  /* upstream 14.6 parity */

  test('resolves a CSS variable origin before applying the pointer offset', async function (assert) {
    await render(
      <template>
        <Motion
          data-testid="box"
          style="--drag-x: 40px"
          @drag={{true}}
          @dragMomentum={{false}}
          @initial={{hash x="var(--drag-x)"}}
        />
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 0, 0);
    pointerMove(20, 0);
    await nextFrames(2);

    assert.true(
      box.style.transform.includes('translateX(60px)'),
      box.style.transform,
    );
  });

  test('parses a px origin before applying the pointer offset', async function (assert) {
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragMomentum={{false}}
          @initial={{hash x="40px"}}
        />
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 0, 0);
    pointerMove(20, 0);
    await nextFrames(2);

    assert.true(
      box.style.transform.includes('translateX(60px)'),
      box.style.transform,
    );
  });

  test('applies the move that sets direction lock', async function (assert) {
    const onDirectionLock = spy();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragDirectionLock={{true}}
          @dragMomentum={{false}}
          @onDirectionLock={{onDirectionLock}}
        />
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 0, 0);
    pointerMove(5, 0);
    await nextFrames(2);
    assert.strictEqual(box.style.transform, '');

    pointerMove(20, 0);
    pointerUp(20, 0);
    await nextFrames(2);

    assert.deepEqual(onDirectionLock.calls, [['x']]);
    assert.true(
      box.style.transform.includes('translateX(20px)'),
      box.style.transform,
    );
  });

  test('compensates layout updates only on axes dragged by the gesture', async function (assert) {
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag="x"
          @dragMomentum={{false}}
          @initial={{hash x=0 y=30}}
        />
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 0, 0);
    pointerMove(50, 0);
    await nextFrames(2);

    visualElementStore.get(box)!.projection!.notifyListeners('didUpdate', {
      delta: { x: { translate: 10 }, y: { translate: 20 } },
      hasLayoutChanged: true,
    });
    await nextFrames(1);

    assert.true(
      box.style.transform.includes('translateX(60px)'),
      box.style.transform,
    );
    assert.true(
      box.style.transform.includes('translateY(30px)'),
      box.style.transform,
    );
  });

  test('releases the previous drag axes when drag is disabled mid-gesture', async function (assert) {
    const onDragEnd = spy();
    class State {
      @tracked drag: 'x' | false = 'x';
    }
    const s = new State();
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{s.drag}}
          @dragSnapToOrigin={{true}}
          @dragMomentum={{false}}
          @initial={{hash x=0 y=40}}
          @onDragEnd={{onDragEnd}}
        />
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 0, 0);
    pointerMove(100, 0);
    await nextFrames(2);
    assert.true(
      box.style.transform.includes('translateX(100px)'),
      box.style.transform,
    );

    s.drag = false;
    await settled();
    await nextFrames(10);

    assert.strictEqual(onDragEnd.calls.length, 1);
    await waitUntil(() => box.style.transform === 'translateY(40px)', {
      timeout: 2000,
    });
    assert.strictEqual(box.style.transform, 'translateY(40px)');
  });

  /* element constraints resolution */

  test('does not double-rebase ref constraints (#2829 class)', async function (assert) {
    const container = createRef<HTMLElement>();
    await render(
      <template>
        <div
          {{container}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 200px; height: 200px"
        >
          <Motion
            data-testid="box"
            style="position: absolute; left: 10px; top: 10px; width: 50px; height: 50px"
            @drag={{true}}
            @dragConstraints={{container}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
          />
        </div>
      </template>,
    );
    const box = byTestId('box');

    pointerDown(box, 60, 60);
    pointerMove(-500, 0);
    await nextFrames(2);

    // Container spans page x 0..200, the 50px box rests at x 10: travel is
    // [-10, 140]. A second rebase shifts both by -layout.min (-10 again).
    assert.true(box.style.transform.includes('-10px'), box.style.transform);
  });

  test('re-reads root scroll before measuring ref constraints', async function (assert) {
    const container = createRef<HTMLElement>();
    await render(
      <template>
        <div
          {{container}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 200px; height: 200px"
        >
          <Motion
            data-testid="box"
            style="position: absolute; left: 10px; top: 10px; width: 50px; height: 50px"
            @drag={{true}}
            @dragConstraints={{container}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
          />
        </div>
      </template>,
    );
    const box = byTestId('box');

    // Let the mount measure its layout first
    await nextFrames(2);

    // The document "scrolls" after mount while the fixed boxes stay put,
    // as the original's stubbed rects do. The root scroll cached at mount
    // is stale. This motion-dom measures ref constraints with the layout
    // rather than on drag start, so measure them as a layout change would.
    Object.defineProperty(document.documentElement, 'scrollTop', {
      configurable: true,
      value: 100,
    });
    try {
      const constraints = getDragControls(box).resolveRefConstraints();
      // With the scroll re-read, the container's page box is y 100..300, so
      // vertical travel is [90, 240]; the stale cache reports [-10, 140].
      assert.deepEqual(constraints.y, { min: 90, max: 240 });
    } finally {
      delete (document.documentElement as { scrollTop?: number }).scrollTop;
      // Don't leave the stale scroll cached on the shared root node
      const root = rootProjectionNode.current;
      if (root) {
        root.scroll = undefined;
        root.updateScroll();
      }
    }
  });

  test('remeasures ref constraints when a layoutScroll ancestor scrolls', async function (assert) {
    const container = createRef<HTMLElement>();
    await render(
      <template>
        <Motion
          data-testid="scroller"
          style="position: fixed; left: 0; top: 0; width: 300px; height: 300px; overflow: auto"
          @layoutScroll={{true}}
        >
          <div
            {{container}}
            data-testid="container"
            style="position: relative; width: 200px; height: 200px"
          >
            <Motion
              data-testid="box"
              style="position: absolute; left: 10px; top: 10px; width: 50px; height: 50px"
              @drag={{true}}
              @dragConstraints={{container}}
              @dragElastic={{0}}
              @dragMomentum={{false}}
            />
          </div>
          <div style="height: 600px"></div>
        </Motion>
      </template>,
    );
    const scroller = byTestId('scroller');
    const box = byTestId('box');

    pointerDown(box, 60, 60);
    pointerMove(0, 0);
    await nextFrames(2);
    pointerUp(0, 0);
    await nextFrames(2);

    // The ancestor scrolls without a layout measurement. Its offset must be
    // removed from the constraints box the same way layoutBox removes it.
    // Real scrolling moves the container with the box, so the travel is
    // the unscrolled [-10, 140] (the original's frozen rects give [70, 220]).
    scroller.scrollTop = 80;

    pointerDown(box, 60, 60);
    pointerMove(0, -500);
    await nextFrames(2);

    const { constraints } = getDragControls(box);
    assert.deepEqual(
      constraints.y,
      { min: -10, max: 140 },
      JSON.stringify(constraints),
    );
  });

  test('repositions the dragged element when constraints shrink on resize', async function (assert) {
    const container = createRef<HTMLElement>();
    await render(
      <template>
        <div
          {{container}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 200px; height: 200px"
        >
          <Motion
            data-testid="box"
            style="position: absolute; left: 10px; top: 10px; width: 50px; height: 50px"
            @drag={{true}}
            @dragConstraints={{container}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
          />
        </div>
      </template>,
    );
    const box = byTestId('box');

    // Drag to the right edge of the 200px container: travel [-10, 140].
    pointerDown(box, 60, 60);
    pointerMove(500, 0);
    await nextFrames(2);
    assert.true(box.style.transform.includes('140px'), box.style.transform);
    pointerUp(500, 0);
    await nextFrames(2);

    // Container shrinks to 100px: travel becomes [-10, 40], progress 1 is 40px.
    byTestId('container').style.width = '100px';
    window.dispatchEvent(new Event('resize'));
    await nextFrames(3);

    assert.true(box.style.transform.includes('40px'), box.style.transform);
  });

  test('leaves an untouched element at its origin when constraints resize', async function (assert) {
    const container = createRef<HTMLElement>();
    await render(
      <template>
        <div
          {{container}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 200px; height: 200px"
        >
          <Motion
            data-testid="box"
            style="position: absolute; left: 10px; top: 10px; width: 50px; height: 50px"
            @drag={{true}}
            @dragConstraints={{container}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
          />
        </div>
      </template>,
    );
    const box = byTestId('box');

    // No drag: the element sits at x=0. Re-projecting progress 0.0667 of the
    // shrunk constraints [-10, 40] would shift it to -6.67px.
    byTestId('container').style.width = '100px';
    window.dispatchEvent(new Event('resize'));
    await nextFrames(3);

    assert.false(
      box.style.transform.includes('translateX(-'),
      box.style.transform,
    );
  });
});

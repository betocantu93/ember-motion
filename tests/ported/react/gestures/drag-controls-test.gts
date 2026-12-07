/**
 * Ported from framer-motion src/gestures/drag/__tests__/use-drag-controls.test.tsx,
 * relative-constraints.test.tsx and layout-compensation.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 *
 * The originals mock getBoundingClientRect; here elements are laid out for
 * real, in a `position: fixed` container at the viewport's top left, so
 * their boxes are the ones the mocks returned.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import {
  MotionConfig,
  createRef,
  motion,
  motionValue,
  useDragControls,
  type DragControls,
} from 'ember-motion';
import { createDelta, visualElementStore } from 'motion-dom';
import type { BoundingBox } from 'motion-utils';
import {
  drag,
  dragFrame,
  mockPagePoint,
  nextFrame,
  pointerUp,
  setupFullScreenContainer,
  sleep,
  spy,
} from './-utils.ts';

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

function pointerAt(
  type: string,
  target: Element,
  clientX: number,
  clientY = 0,
) {
  target.dispatchEvent(
    new PointerEvent(type, {
      isPrimary: true,
      bubbles: true,
      button: 0,
      buttons: type === 'pointerup' ? 0 : 1,
      clientX,
      clientY,
    }),
  );
}

module('react | gestures | drag | useDragControls', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  test('.start triggers dragging on a different component', async function (assert) {
    const onDragStart = spy();
    const dragControls = useDragControls();
    const start = (e: PointerEvent) => dragControls.start(e);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <div {{on "pointerdown" start}} data-testid="drag-handle"></div>
          <motion.div
            @drag={{true}}
            @onDragStart={{onDragStart}}
            @dragControls={{dragControls}}
            data-testid="draggable"
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(
      byTestId('draggable'),
      byTestId('drag-handle'),
    ).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);
  });

  test('.start triggers dragging on its parent', async function (assert) {
    const onDragStart = spy();
    const dragControls = useDragControls();
    const start = (e: PointerEvent) => dragControls.start(e);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <div {{on "pointerdown" start}} data-testid="drag-handle">
            <motion.div
              @drag={{true}}
              @onDragStart={{onDragStart}}
              @dragControls={{dragControls}}
              data-testid="draggable"
            />
          </div>
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(
      byTestId('draggable'),
      byTestId('drag-handle'),
    ).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);
  });

  test('dragControls can be updated', async function (assert) {
    const onDragStart = spy();
    const controls1 = useDragControls();
    const controls2 = useDragControls();
    class State {
      @tracked useFirst = true;
      get dragControls(): DragControls {
        return this.useFirst ? controls1 : controls2;
      }
      start = (e: PointerEvent) => this.dragControls.start(e);
      switch = () => (this.useFirst = false);
    }
    const s = new State();

    await render(
      <template>
        <button
          type="button"
          data-testid="switch"
          {{on "click" s.switch}}
        ></button>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <div {{on "pointerdown" s.start}} data-testid="drag-handle"></div>
          <motion.div
            @drag={{true}}
            @onDragStart={{onDragStart}}
            @dragControls={{s.dragControls}}
            data-testid="draggable"
          />
        </MotionConfig>
      </template>,
    );

    let pointer = await drag(byTestId('draggable'), byTestId('drag-handle')).to(
      100,
      100,
    );
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);

    await click(byTestId('switch'));
    await nextFrame();

    pointer = await drag(byTestId('draggable'), byTestId('drag-handle')).to(
      100,
      100,
    );
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 2);
  });

  test('snapToCursor centres the element under the pointer on every drag start', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    const dragControls = useDragControls();
    const start = (e: PointerEvent) =>
      dragControls.start(e, { snapToCursor: true });

    // A 100x100 element laid out at (500, 0)
    await render(
      <template>
        <div
          style="position: fixed; left: 0; top: 0; width: 1000px; height: 1000px"
        >
          <div
            {{on "pointerdown" start}}
            data-testid="drag-handle"
            style="width: 10px; height: 10px"
          ></div>
          <motion.div
            @drag={{true}}
            @dragControls={{dragControls}}
            @dragListener={{false}}
            @initial={{hash x=100 y=40}}
            @style={{hash x=x y=y}}
            data-testid="draggable"
            style="position: absolute; left: 500px; top: 0; width: 100px; height: 100px"
          />
        </div>
      </template>,
    );
    await nextFrame();

    const handle = byTestId('drag-handle');
    const snapTo = (clientX: number, clientY: number) => {
      pointerAt('pointerdown', handle, clientX, clientY);
      pointerUp(handle);
    };

    assert.strictEqual(x.get(), 100);
    assert.strictEqual(y.get(), 40);

    snapTo(50, 50);
    assert.strictEqual(x.get(), -500);
    assert.strictEqual(y.get(), 0);

    // Simulate the element having been dragged elsewhere
    x.set(-350);
    y.set(50);
    // Unlike the mocked layout, the real one updates when the frame renders
    await nextFrame();

    snapTo(50, 50);
    assert.strictEqual(x.get(), -500);
    assert.strictEqual(y.get(), 0);
  });
});

/* -------------------------------------------------------------------- */

async function dragBy(element: Element, distance: number) {
  pointerAt('pointerdown', element, 0);
  for (const pageX of [Math.sign(distance), distance]) {
    pointerAt('pointermove', document.body, pageX);
    await dragFrame.postRender();
    await settled();
  }
  pointerAt('pointerup', document.body, distance);
  await nextFrame();
}

module('react | gestures | drag | relative dragConstraints', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);

  // A 100x100 element laid out at (200, 0) inside a 1000x1000 container
  test('are relative to where the element is laid out', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <div
          style="position: fixed; left: 0; top: 0; width: 1000px; height: 1000px"
        >
          <motion.div
            data-testid="draggable"
            style="position: absolute; left: 200px; top: 0; width: 100px; height: 100px"
            @drag="x"
            @dragConstraints={{hash left=-50 right=50}}
            @dragElastic={{false}}
            @dragMomentum={{false}}
            @style={{hash x=x}}
          />
        </div>
      </template>,
    );
    const element = byTestId('draggable');

    await dragBy(element, 20);
    assert.strictEqual(x.get(), 20);

    await dragBy(element, 100);
    assert.strictEqual(x.get(), 50);

    await dragBy(element, -200);
    assert.strictEqual(x.get(), -50);
  });

  test('stay relative after onMeasureDragConstraints has returned constraints', async function (assert) {
    const x = motionValue(0);
    const onMeasure = spy((constraints: BoundingBox) => constraints);
    const ref = createRef<HTMLDivElement>();
    class State {
      @tracked relative = false;
      get constraints() {
        return this.relative ? { left: -50, right: 50 } : ref;
      }
    }
    const s = new State();

    await render(
      <template>
        <div
          {{ref}}
          style="position: fixed; left: 0; top: 0; width: 1000px; height: 1000px"
        >
          <motion.div
            data-testid="draggable"
            style="position: absolute; left: 200px; top: 0; width: 100px; height: 100px"
            @drag="x"
            @dragConstraints={{s.constraints}}
            @dragElastic={{false}}
            @dragMomentum={{false}}
            @onMeasureDragConstraints={{onMeasure}}
            @style={{hash x=x}}
          />
        </div>
      </template>,
    );
    const element = byTestId('draggable');

    // The container allows 200px to the left and 700px to the right.
    await dragBy(element, 20);
    assert.true(onMeasure.callCount > 0);
    assert.strictEqual(x.get(), 20);

    s.relative = true;
    await settled();

    await dragBy(element, 10);
    assert.strictEqual(x.get(), 30);

    await dragBy(element, 100);
    assert.strictEqual(x.get(), 50);
  });

  test("leave an edge they don't set to dragTransition", async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <div
          style="position: fixed; left: 0; top: 0; width: 1000px; height: 1000px"
        >
          <motion.div
            data-testid="draggable"
            style="position: absolute; left: 200px; top: 0; width: 100px; height: 100px"
            @drag="x"
            @dragConstraints={{hash right=100}}
            @dragElastic={{false}}
            @dragMomentum={{false}}
            @dragTransition={{hash
              min=-20
              bounceStiffness=300000
              bounceDamping=1000000
            }}
            @style={{hash x=x}}
          />
        </div>
      </template>,
    );

    await dragBy(byTestId('draggable'), -50);
    await sleep(50);

    // A spring this stiff has brought it back to `min` by now
    assert.true(Math.abs(x.get() + 20) < 0.01, `x is ${x.get()}`);
  });
});

/* -------------------------------------------------------------------- */

/**
 * Fire a layout change on a dragged element's projection node, as if its
 * layout moved by `x`/`y` during the drag.
 */
function shiftLayout(element: Element, x: number, y: number) {
  const delta = createDelta();
  delta.x.translate = x;
  delta.y.translate = y;
  visualElementStore.get(element)!.projection!.notifyListeners('didUpdate', {
    delta,
    hasLayoutChanged: true,
  });
}

module('react | gestures | drag | layout compensation', function (hooks) {
  setupRenderingTest(hooks);
  // Release the global drag lock even if a test fails mid-gesture
  hooks.afterEach(() => {
    pointerUp(document.body);
  });

  test('only compensates layout changes on the drag axis (#2255)', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag="x"
            @layout={{true}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );
    const element = byTestId('el');

    const pointer = await drag(element).to(100, 0);
    assert.strictEqual(x.get(), 100);

    shiftLayout(element, -50, 50);

    // x keeps the element under the pointer, y follows its new layout
    assert.strictEqual(x.get(), 50);
    assert.strictEqual(y.get(), 0);

    await pointer.to(110, 0);
    assert.strictEqual(x.get(), 60);
    assert.strictEqual(y.get(), 0);

    pointer.end();
  });

  test('only compensates the locked axis with dragDirectionLock', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @dragDirectionLock={{true}}
            @layout={{true}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );
    const element = byTestId('el');

    const pointer = await drag(element).to(100, 0);
    assert.strictEqual(x.get(), 100);

    shiftLayout(element, -50, 50);

    // Locked to x, so y isn't dragged and won't snap back on release
    assert.strictEqual(x.get(), 50);
    assert.strictEqual(y.get(), 0);

    pointer.end();
  });

  test('compensates every axis when dragging both', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @layout={{true}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );
    const element = byTestId('el');

    const pointer = await drag(element).to(100, 100);

    shiftLayout(element, -50, 50);
    assert.strictEqual(x.get(), 50);
    assert.strictEqual(y.get(), 150);

    pointer.end();
  });
});

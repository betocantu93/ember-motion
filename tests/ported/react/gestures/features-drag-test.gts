/**
 * Ported from framer-motion src/render/dom/__tests__/features-drag.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 *
 * The original runs these with the lightweight `domDrag` bundle through
 * `<LazyMotion>`. ember-motion has no LazyMotion, so they run with the
 * regular `motion` components (see PORTING-NOTES-gestures.md). Layout is
 * real instead of mocked.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import {
  MotionConfig,
  createRef,
  motion,
  motionValue,
  useDragControls,
} from 'ember-motion';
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

module('react | gestures | features-drag', function (hooks) {
  setupRenderingTest(hooks);
  setupFullScreenContainer(hooks);
  hooks.afterEach(() => {
    pointerUp(document.body);
  });

  test('handles drag start, move, and end', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    const onDragStart = spy();
    const onDrag = spy();
    const onDragEnd = spy();

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="box"
            @drag={{true}}
            @dragMomentum={{false}}
            @style={{hash x=x y=y}}
            @onDragStart={{onDragStart}}
            @onDrag={{onDrag}}
            @onDragEnd={{onDragEnd}}
          />
        </MotionConfig>
      </template>,
    );
    await nextFrame();

    const pointer = await drag(byTestId('box')).to(10, 5);
    await pointer.to(60, 40);
    pointer.end();
    await nextFrame();

    assert.strictEqual(onDragStart.callCount, 1);
    assert.true(onDrag.callCount > 0);
    assert.strictEqual(onDragEnd.callCount, 1);
    assert.strictEqual(x.get(), 60);
    assert.strictEqual(y.get(), 40);
  });

  test('applies relative object constraints and dragElastic', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="box"
            @drag="x"
            @dragConstraints={{hash left=-50 right=50}}
            @dragElastic={{0.5}}
            @dragMomentum={{false}}
            @style={{hash x=x}}
          />
        </MotionConfig>
      </template>,
    );
    await nextFrame();

    const pointer = await drag(byTestId('box')).to(1, 0);
    await pointer.to(150, 0);

    // 50 within constraints + 0.5 * 100 past right edge = 100
    assert.strictEqual(x.get(), 100);
    pointer.end();
  });

  test('applies ref dragConstraints, onMeasureDragConstraints, and resizes', async function (assert) {
    const x = motionValue(0);
    const onMeasure = spy();
    const containerRef = createRef<HTMLDivElement>();

    await render(
      <template>
        <div
          {{containerRef}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 400px; height: 200px"
        >
          <motion.div
            data-testid="box"
            style="width: 100px; height: 100px"
            @drag="x"
            @dragConstraints={{containerRef}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
            @onMeasureDragConstraints={{onMeasure}}
            @style={{hash x=x}}
          />
        </div>
      </template>,
    );
    await nextFrame();

    assert.deepEqual(onMeasure.lastCall?.[0], {
      left: 0,
      right: 300,
      top: 0,
      bottom: 100,
    });

    const element = byTestId('box');
    pointerAt('pointerdown', element, 0);
    for (const pageX of [1, 500]) {
      pointerAt('pointermove', document.body, pageX);
      await dragFrame.postRender();
    }
    pointerAt('pointerup', document.body, 500);
    await nextFrame();

    assert.strictEqual(x.get(), 300);

    // Resize container and verify element repositions proportionally
    byTestId('container').style.width = '200px';
    window.dispatchEvent(new Event('resize'));
    await nextFrame();

    assert.strictEqual(x.get(), 100);
  });

  test('measures ref dragConstraints again after a re-render moves the element', async function (assert) {
    const y = motionValue(0);
    const containerRef = createRef<HTMLDivElement>();
    class State {
      @tracked offset = 0;
      get spacer() {
        return `height: ${this.offset}px`;
      }
    }
    const s = new State();

    const move = async (pageY: number) => {
      pointerAt('pointermove', document.body, 0, pageY);
      await dragFrame.postRender();
    };

    await render(
      <template>
        <div
          {{containerRef}}
          data-testid="container"
          style="position: fixed; left: 0; top: 0; width: 100px; height: 400px"
        >
          <div style={{s.spacer}}></div>
          <motion.div
            data-testid="box"
            style="width: 100px; height: 100px"
            @drag="y"
            @dragConstraints={{containerRef}}
            @dragElastic={{0}}
            @dragMomentum={{false}}
            @style={{hash y=y}}
          />
        </div>
      </template>,
    );
    await nextFrame();

    // Content above the box grows, moving it 100px down its container
    s.offset = 100;
    await settled();
    await nextFrame();

    pointerAt('pointerdown', byTestId('box'), 0, 0);
    await move(1);
    await move(1000);
    assert.strictEqual(y.get(), 200);
    await move(-1000);
    assert.strictEqual(y.get(), -100);
    pointerAt('pointerup', document.body, 0, -1000);
  });

  test('supports dragMomentum inertia on release', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="box"
            @drag="x"
            @dragMomentum={{true}}
            @style={{hash x=x}}
          />
        </MotionConfig>
      </template>,
    );
    await nextFrame();

    const pointer = await drag(byTestId('box')).to(10, 0);
    await pointer.to(100, 0);
    pointer.end();
    await sleep(50);
    assert.true(x.get() > 100, `x is ${x.get()}`);
  });

  test('supports dragSnapToOrigin', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="box"
            @drag="x"
            @dragSnapToOrigin={{true}}
            @dragTransition={{hash
              bounceStiffness=300000
              bounceDamping=1000000
            }}
            @style={{hash x=x}}
          />
        </MotionConfig>
      </template>,
    );
    await nextFrame();

    const pointer = await drag(byTestId('box')).to(10, 0);
    await pointer.to(100, 0);
    assert.strictEqual(x.get(), 100);

    pointer.end();
    await sleep(80);
    assert.true(Math.abs(x.get()) < 0.5, `x is ${x.get()}`);
  });

  test('supports useDragControls with dragListener={false}', async function (assert) {
    const onDragStart = spy();
    const controls = useDragControls();
    const start = (e: PointerEvent) => controls.start(e);

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <div data-testid="handle" {{on "pointerdown" start}}></div>
          <motion.div
            data-testid="box"
            @drag={{true}}
            @dragControls={{controls}}
            @dragListener={{false}}
            @onDragStart={{onDragStart}}
          />
        </MotionConfig>
      </template>,
    );
    await nextFrame();

    // Direct drag on box should not start because dragListener={false}
    let pointer = await drag(byTestId('box')).to(50, 50);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 0);

    // Starting via handle + dragControls should start dragging
    pointer = await drag(byTestId('box'), byTestId('handle')).to(50, 50);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);
  });
});

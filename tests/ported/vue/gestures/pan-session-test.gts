/**
 * Ported from motion-v src/features/gestures/pan/__tests__/pan-session.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { Motion } from 'ember-motion';
import {
  delay,
  nextFrame,
  nextFrames,
  pointerDown,
  pointerMove,
  pointerUp,
  pointerUpOn,
} from './-utils.ts';

const box = () => document.querySelector('[data-testid="box"]') as HTMLElement;

module('vue | gestures | pan session reliability', function (hooks) {
  setupRenderingTest(hooks);

  const scrollY = Object.getOwnPropertyDescriptor(window, 'scrollY');
  hooks.afterEach(() => {
    // End any session a failing assertion left stranded so it can't hold the
    // global drag lock into the next test.
    pointerUp(0, 0);
    if (scrollY) Object.defineProperty(window, 'scrollY', scrollY);
  });

  test('ends the gesture when a descendant stopPropagations pointerup (#2794)', async function (assert) {
    await render(
      <template>
        <Motion data-testid="box" @drag={{true}} @dragMomentum={{false}} />
      </template>,
    );
    const el = box();

    pointerDown(el, 0, 0);
    pointerMove(100, 0);
    await nextFrames(2);
    assert.true(el.style.transform.includes('100px'), el.style.transform);

    // A descendant handler swallowing pointerup must not strand the session.
    el.addEventListener('pointerup', (e) => e.stopPropagation());
    pointerUpOn(el, 100, 0);

    pointerMove(150, 0);
    await nextFrames(2);
    assert.true(el.style.transform.includes('100px'), el.style.transform);
  });

  test('flushes a pending pointermove before pointerup', async function (assert) {
    const points: number[] = [];
    const onDrag = (_e: PointerEvent, info: { point: { x: number } }) =>
      points.push(info.point.x);
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragMomentum={{false}}
          @onDrag={{onDrag}}
        />
      </template>,
    );
    const el = box();

    pointerDown(el, 0, 0);
    pointerMove(50, 0);
    await nextFrames(2);
    assert.strictEqual(points.at(-1), 50);

    // Browsers flush coalesced moves right before pointerup; no frame runs
    // between the last move and the up.
    pointerMove(100, 0);
    pointerUp(100, 0);
    await nextFrames(2);

    assert.strictEqual(points.at(-1), 100);
  });

  test('settles window scroll before storing the next pointer point', async function (assert) {
    const points: number[] = [];
    const onDrag = (_e: PointerEvent, info: { point: { y: number } }) =>
      points.push(info.point.y);
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragMomentum={{false}}
          @onDrag={{onDrag}}
        />
      </template>,
    );
    const el = box();

    pointerDown(el, 0, 0);
    pointerMove(0, 10);
    await nextFrames(2);

    // A real PointerEvent's pageY follows the page's own scroll, which the
    // test page doesn't have; the event coordinate is the page point here.
    Object.defineProperty(window, 'scrollY', {
      configurable: true,
      value: 100,
    });
    pointerMove(0, 120);
    await nextFrames(2);
    assert.strictEqual(points.at(-1), 120);

    window.dispatchEvent(new Event('scroll'));
    await nextFrames(2);

    assert.strictEqual(points.at(-1), 120);
  });

  test('measures flick velocity from the flick, not the pointer-down point', async function (assert) {
    let endVelocityX = 0;
    const onDragEnd = (_e: PointerEvent, info: { velocity: { x: number } }) => {
      endVelocityX = info.velocity.x;
    };
    await render(
      <template>
        <Motion
          data-testid="box"
          @drag={{true}}
          @dragMomentum={{false}}
          @onDragEnd={{onDragEnd}}
        />
      </template>,
    );
    const el = box();

    // Press, hold still well past the 100ms velocity window, then flick.
    pointerDown(el, 0, 0);
    await delay(300);
    pointerMove(50, 0);
    await nextFrame();
    pointerMove(100, 0);
    await nextFrame();
    pointerUp(100, 0);
    await nextFrames(2);

    // Flick of 50px in one frame (~16ms) is about 3000 px/s; diluted by the
    // hold it would read about 100px / 300ms, or 300 px/s.
    assert.true(endVelocityX > 1500, `velocity ${endVelocityX}`);
  });
});

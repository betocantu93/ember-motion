/* eslint-disable @typescript-eslint/no-explicit-any -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from motion-v (MIT):
 * - packages/motion/src/components/__tests__/svg.test.ts
 * - packages/motion/src/components/__tests__/transform-template.test.ts
 * - packages/motion/src/components/__tests__/dom-exports.test.ts
 * - packages/motion/src/components/__tests__/arc.test.ts
 * - packages/motion/src/components/__tests__/fx.test.ts
 *
 * `<Motion as="path">` maps to `<motion.path>` (inside an `<svg>`, as
 * Glimmer creates elements in their parent's namespace).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import {
  arc,
  drag,
  motion,
  Motion,
  motionValue,
  processFrame,
  scopeMotion,
} from 'ember-motion';
import {
  drag as domDrag,
  processFrame as domProcessFrame,
  scopeMotion as domScopeMotion,
  type ArcOptions,
  type MotionPath,
} from 'motion-dom';
import { byTestId, spy, wait } from '../../react/motion/-utils.ts';

/**
 * motion-v (on motion-dom 14) renders these style values as attributes. On
 * motion-dom 15, which ember-motion uses, an SVG value the browser has as a
 * CSS property (like `stroke`) is written to style once it changes, so these
 * check the rendered value follows the motion value, and that `opacity`
 * (always CSS) is never an attribute.
 */
module('ported(vue) | components | svg row-value', function (hooks) {
  setupRenderingTest(hooks);

  test('should render initial value', async function (assert) {
    const opacity = motionValue(0);
    const stroke = motionValue('red');
    await render(
      <template>
        <svg><motion.path
            data-testid="path"
            @style={{hash opacity=opacity stroke=stroke}}
          /></svg>
      </template>,
    );
    const path = byTestId<SVGPathElement>('path');
    assert.strictEqual(path.style.opacity, '0');
    assert.strictEqual(getComputedStyle(path).stroke, 'rgb(255, 0, 0)');
    assert.notOk(path.getAttribute('opacity'));

    opacity.set(1);
    stroke.set('blue');
    await wait(100);
    assert.strictEqual(path.style.opacity, '1');
    assert.strictEqual(getComputedStyle(path).stroke, 'rgb(0, 0, 255)');
    assert.notOk(path.getAttribute('opacity'));
  });

  test('should update stroke-width', async function (assert) {
    const strokeWidth = motionValue(2);
    await render(
      <template>
        <svg><motion.path
            data-testid="path"
            @style={{hash strokeWidth=strokeWidth}}
          /></svg>
      </template>,
    );
    const path = byTestId<SVGPathElement>('path');
    assert.strictEqual(getComputedStyle(path).strokeWidth, '2px');

    strokeWidth.set(4);
    await wait(100);
    assert.strictEqual(getComputedStyle(path).strokeWidth, '4px');
  });
});

module('ported(vue) | components | transformTemplate', function (hooks) {
  setupRenderingTest(hooks);

  test('formats the transform written on each re-render', async function (assert) {
    const p = trackedObject({ label: 'a' });
    const transformTemplate = (_: unknown, generated: string) =>
      `${generated} rotate(1deg)`;
    await render(
      <template>
        <motion.div
          data-testid="el"
          @style={{hash x=10}}
          @transformTemplate={{transformTemplate}}
        >{{p.label}}</motion.div>
      </template>,
    );
    const element = byTestId('el');
    assert.strictEqual(
      element.style.transform,
      'translateX(10px) rotate(1deg)',
    );

    p.label = 'b';
    await settled();
    assert.strictEqual(element.textContent, 'b');
    assert.strictEqual(
      element.style.transform,
      'translateX(10px) rotate(1deg)',
    );
  });
});

module('ported(vue) | components | DOM exports', function () {
  test('exposes the shared motion-dom APIs through the public entry', function (assert) {
    assert.strictEqual(drag, domDrag);
    assert.strictEqual(scopeMotion, domScopeMotion);
    assert.strictEqual(processFrame, domProcessFrame);
  });
});

/**
 * Samples a curve through the public `arc().interpolateProjection()` hook.
 * `interpolateProjection` samples `from = {fromX, fromY}` to the layout
 * origin `{0, 0}`, so a chord "travelling right" is an element offset to
 * the left (`fromX < 0`) moving back to 0.
 */
function project(opts: ArcOptions, fromX: number, fromY: number) {
  const delta = { x: { translate: fromX }, y: { translate: fromY } } as never;
  return arc(opts).interpolateProjection(delta)!;
}

const close = (a: number, b: number) => Math.abs(a - b) < 0.005;

module(
  'ported(vue) | components | arc() interpolateProjection geometry',
  function () {
    test('returns the from point at t=0 and the layout origin at t=1', function (assert) {
      const interp = project({ strength: 1 }, -200, 0);
      assert.true(close(interp(0).x, -200));
      assert.true(close(interp(0).y, 0));
      assert.true(close(interp(1).x, 0));
      assert.true(close(interp(1).y, 0));
    });

    test('strength=1 horizontal bulges perpendicular by ~half travel at t=0.5', function (assert) {
      const mid = project({ strength: 1 }, -200, 0)(0.5);
      assert.true(close(mid.x, -100), String(mid.x));
      assert.true(close(Math.abs(mid.y), 100), String(mid.y));
    });

    test('strength=0 produces a straight line at the midpoint', function (assert) {
      const mid = project({ strength: 0 }, -200, 100)(0.5);
      assert.true(close(mid.x, -100));
      assert.true(close(mid.y, 50));
    });

    test('default strength (no options) produces a curve', function (assert) {
      const mid = project({}, -200, 0)(0.5);
      assert.ok(Math.abs(mid.y) > 0);
    });

    test('direction="cw" bulges the opposite side from "ccw"', function (assert) {
      const cw = project({ strength: 1, direction: 'cw' }, -200, 0)(0.5);
      const ccw = project({ strength: 1, direction: 'ccw' }, -200, 0)(0.5);
      assert.strictEqual(Math.sign(cw.y), -Math.sign(ccw.y));
    });

    test('auto direction bulges the same screen side across a clean reversal', function (assert) {
      const right = project({ strength: 1 }, -200, 0)(0.5);
      const left = project({ strength: 1 }, 200, 0)(0.5);
      assert.strictEqual(Math.sign(right.y), Math.sign(left.y));
    });

    test('peak shifts the apex along the chord', function (assert) {
      const early = project({ strength: 1, peak: 0.2 }, -200, 0)(0.5);
      const late = project({ strength: 1, peak: 0.8 }, -200, 0)(0.5);
      assert.ok(early.x < late.x);
    });

    test('rotate false omits rotate', function (assert) {
      assert.strictEqual(
        project({ strength: 1 }, -200, 0)(0.5).rotate,
        undefined,
      );
    });

    test('rotate true returns rotation normalized to 0 at the endpoints', function (assert) {
      const interp = project({ strength: 1, rotate: true }, -200, 0);
      assert.notStrictEqual(interp(0.5).rotate, undefined);
      assert.true(close(interp(0).rotate!, 0));
      assert.true(close(interp(1).rotate!, 0));
    });

    test('rotate number scales rotation intensity', function (assert) {
      const full = project({ strength: 1, rotate: 1 }, -200, 0)(0.25);
      const half = project({ strength: 1, rotate: 0.5 }, -200, 0)(0.25);
      assert.true(close(Math.abs(half.rotate!), Math.abs(full.rotate!) * 0.5));
    });

    test('does not arc for movements below the 20px minimum distance', function (assert) {
      assert.strictEqual(
        arc({ strength: 1 }).interpolateProjection({
          x: { translate: -10 },
          y: { translate: 0 },
        } as never),
        undefined,
      );
    });
  },
);

module(
  'ported(vue) | components | transition.path integration',
  function (hooks) {
    setupRenderingTest(hooks);

    test('exports arc() returning a MotionPath with both hooks', function (assert) {
      const path = arc();
      assert.strictEqual(typeof path.animateValues, 'function');
      assert.strictEqual(typeof path.interpolateProjection, 'function');
    });

    test('routes transition.path into the keyframe pipeline (path hook is invoked)', async function (assert) {
      const animateVisualElement = spy();
      const spyPath: MotionPath = {
        animateVisualElement,
        interpolateProjection: () => undefined,
      };
      await render(
        <template>
          <motion.div
            @animate={{hash x=200 y=100}}
            @transition={{hash path=spyPath duration=0}}
          />
        </template>,
      );
      await wait(30);
      assert.ok(animateVisualElement.calls.length > 0);
      const target = animateVisualElement.calls[0]![1] as Record<
        string,
        unknown
      >;
      assert.strictEqual(target.x, 200);
      assert.strictEqual(target.y, 100);
    });

    test('routes transition.path through animateValues for DOM elements', async function (assert) {
      const animateValues = spy();
      const spyPath: MotionPath = {
        animateValues,
        interpolateProjection: () => undefined,
      };
      await render(
        <template>
          <motion.div
            @animate={{hash x=200 y=100}}
            @transition={{hash path=spyPath duration=0}}
          />
        </template>,
      );
      await wait(30);
      assert.ok(animateValues.calls.length > 0);
      const target = animateValues.calls[0]![1] as Record<string, unknown>;
      assert.strictEqual(target.x, 200);
      assert.strictEqual(target.y, 100);
    });

    test('real arc() drives x/y to the target on completion', async function (assert) {
      const path = arc();
      await render(
        <template>
          <motion.div
            data-testid="motion"
            @animate={{hash x=200 y=100}}
            @transition={{hash path=path duration=0}}
          />
        </template>,
      );
      await wait(60);
      const transform = byTestId('motion').style.transform;
      assert.ok(transform.includes('200'), transform);
      assert.ok(transform.includes('100'), transform);
    });
  },
);

module('ported(vue) | components | fx marker', function (hooks) {
  setupRenderingTest(hooks);

  const values = [
    true,
    false,
    '',
    undefined,
    true,
    false,
    true,
    undefined,
  ] as const;
  const expectMarker = (
    assert: Assert,
    element: Element,
    enabled: boolean,
    label: string,
  ) => {
    assert.strictEqual(element.matches('[fx]'), enabled, label);
    assert.strictEqual(element.getAttribute('fx'), enabled ? '' : null, label);
  };

  test('<motion.div>, <motion.svg>, <motion.input>, <Motion> and {{motion}} normalize boolean, bare, omitted and repeated updates', async function (assert) {
    const p = trackedObject<{ fx: any }>({ fx: undefined });
    await render(
      <template>
        <motion.div data-testid="html" @fx={{p.fx}} />
        <motion.svg data-testid="svg" @fx={{p.fx}} />
        <motion.input data-testid="input" @fx={{p.fx}} />
        <Motion data-testid="generic" @fx={{p.fx}} />
        <div data-testid="modifier" {{motion fx=p.fx}}></div>
      </template>,
    );
    const targets = ['html', 'svg', 'input', 'generic', 'modifier'];
    for (const id of targets)
      expectMarker(assert, byTestId(id), false, `${id}: omitted`);

    for (const fx of values) {
      p.fx = fx;
      await settled();
      for (const id of targets) {
        expectMarker(
          assert,
          byTestId(id),
          fx === true || fx === '',
          `${id}: ${String(fx)}`,
        );
      }
    }
  });
});

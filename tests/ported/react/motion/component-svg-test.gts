/* eslint-disable @typescript-eslint/no-explicit-any, @typescript-eslint/no-unsafe-assignment, @typescript-eslint/no-unsafe-member-access, @typescript-eslint/unbound-method -- loosely typed props and motion-dom internals in ported tests */
/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/component-svg.test.tsx (MIT).
 *
 * SVG attributes that are motion values are passed as args (`@r`); static
 * attributes are plain attributes, as Glimmer renders them.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '@ember/reactive/collections';
import { motion, useMotionValue, useTransform } from 'ember-motion';
import { byTestId, nextFrame, wait } from './-utils.ts';

module('ported(react) | motion | SVG', function (hooks) {
  setupRenderingTest(hooks);

  test("doesn't add translateZ", async function (assert) {
    await render(
      <template>
        <svg>
          <motion.g data-testid="g" @initial={{hash x=100}} />
          <motion.g data-testid="h" @style={{hash x=100}} />
        </svg>
      </template>,
    );
    assert.strictEqual(byTestId('g').style.transform, 'translateX(100px)');
    assert.strictEqual(byTestId('h').style.transform, 'translateX(100px)');
  });

  test('renders WAAPI-accelerated clipPath and filter as style', async function (assert) {
    await render(
      <template>
        <svg>
          <motion.circle
            data-testid="circle"
            @initial={{hash clipPath="circle(50%)" filter="blur(2px)"}}
          />
        </svg>
      </template>,
    );
    const circle = byTestId<SVGCircleElement>('circle');
    assert.strictEqual(circle.style.clipPath, 'circle(50%)');
    assert.strictEqual(circle.style.filter, 'blur(2px)');
    assert.strictEqual(circle.getAttribute('clip-path'), null);
    assert.strictEqual(circle.getAttribute('filter'), null);
  });

  test('accepts attrX/attrY/attrScale', async function (assert) {
    await render(
      <template>
        <svg><motion.circle
            @animate={{hash attrX=1 attrY=2 attrScale=3}}
          /></svg>
      </template>,
    );
    assert.ok(true);
  });

  test('recognises MotionValues in attributes', async function (assert) {
    const r = useMotionValue(40);
    const fill = useTransform(r, [40, 100], ['#00f', '#f00']);
    await render(
      <template>
        <svg>
          <motion.circle
            cx="125"
            cy="125"
            @r={{r}}
            @fill={{fill}}
            @animate={{hash r=100}}
            @transition={{hash type=false}}
          />
        </svg>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(r.get(), 100);
    assert.strictEqual(fill.get(), 'rgba(255, 0, 0, 1)');
  });

  test('motion svg elements accept refs', async function (assert) {
    await render(
      <template>
        <svg><motion.text data-testid="t">Motion</motion.text></svg>
      </template>,
    );
    assert.ok(byTestId('t') instanceof SVGTextElement);
  });

  test("doesn't calculate transformOrigin for <svg /> elements", async function (assert) {
    await render(
      <template>
        <motion.svg data-testid="svg" @animate={{hash rotate=100}} />
      </template>,
    );
    await nextFrame();
    assert.notStrictEqual(byTestId('svg').style.transformOrigin, '0px 0px');
  });

  test("doesn't throw if animating unencountered value", async function (assert) {
    const animation = {
      strokeDasharray: ['1px, 200px', '100px, 200px', '100px, 200px'],
      strokeDashoffset: [0, -15, -125],
      transition: { duration: 1.4, ease: 'linear' },
    };
    await render(
      <template>
        <motion.svg @animate={{hash rotate=100}}>
          <motion.circle @animate={{animation}} />
        </motion.svg>
      </template>,
    );
    await nextFrame();
    assert.ok(true);
  });

  test("doesn't read viewBox as '0 0 0 0'", async function (assert) {
    await render(
      <template>
        <motion.svg
          data-testid="svg"
          viewBox="0 0 100 100"
          @transition={{hash delay=1}}
          @animate={{hash viewBox="100 100 200 200"}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(byTestId('svg').getAttribute('viewBox'), '0 0 100 100');
  });

  test('MotionValue can be used for transform attribute on g element', async function (assert) {
    // Chrome only accepts a CSS transform with units, unlike jsdom
    const transformValue = useMotionValue('translate(50px, 50px)');
    await render(
      <template>
        <svg>
          <motion.g data-testid="g" @transform={{transformValue}}>
            <motion.rect width="50" height="50" />
          </motion.g>
        </svg>
      </template>,
    );
    await nextFrame();
    const g = byTestId('g');
    // The transform should NOT be rendered as "[object Object]"
    assert.notStrictEqual(g.getAttribute('transform'), '[object Object]');
    // It should be applied as a CSS style transform
    assert.strictEqual(g.style.transform, 'translate(50px, 50px)');
  });

  test('spring with an unset stiffness prop never renders NaN points', async function (assert) {
    // An unset optional arg forwarded into the transition
    const stiffness = undefined;
    await render(
      <template>
        <svg>
          <motion.polygon
            @initial={{hash points="150,5 75,200 225,200"}}
            @animate={{hash points="150,5 50,180 250,180"}}
            @transition={{hash type="spring" stiffness=stiffness}}
          />
        </svg>
      </template>,
    );
    const polygon = document.querySelector('polygon')!;
    const rendered: string[] = [];
    const observer = new MutationObserver(() =>
      rendered.push(polygon.getAttribute('points')!),
    );
    observer.observe(polygon, { attributeFilter: ['points'] });
    for (let i = 0; i < 10; i++) await nextFrame();
    observer.disconnect();

    assert.ok(rendered.length > 1, String(rendered.length));
    for (const points of rendered) {
      for (const coord of points.split(/[ ,]/u)) {
        assert.true(Number.isFinite(Number(coord)), points);
      }
    }
  });

  test('never writes undefined or NaN points while resolving the origin', async function (assert) {
    const original = Element.prototype.setAttribute;
    const written: string[] = [];
    Element.prototype.setAttribute = function (
      this: Element,
      name: string,
      value: string,
    ) {
      if (name === 'points') written.push(String(value));
      return original.call(this, name, value);
    };
    try {
      const pointPairs = [
        ['0,20 550,38', '720,38 712,50 389,50 380,36'],
        ['710,38 712,50 389,50 380,36', '850,38 830,50 400,50 390,36'],
      ].map(([from, to], i) => ({
        from,
        animate: { points: to },
        transition: { delay: 0.2 * i, duration: 3, type: 'spring' },
      }));
      await render(
        <template>
          <svg>
            {{#each pointPairs as |pair|}}
              <motion.polygon
                points={{pair.from}}
                @animate={{pair.animate}}
                @transition={{pair.transition}}
              />
            {{/each}}
          </svg>
        </template>,
      );
      for (let i = 0; i < 20; i++) await nextFrame();
    } finally {
      Element.prototype.setAttribute = original;
    }
    assert.ok(written.length > 1);
    for (const points of written)
      assert.notOk(/NaN|undefined/u.test(points), points);
    document
      .querySelectorAll('polygon')
      .forEach((polygon) =>
        assert.notOk(/NaN|undefined/u.test(polygon.getAttribute('points')!)),
      );
  });

  test('animates viewBox', async function (assert) {
    await render(
      <template>
        <motion.svg
          data-testid="svg"
          viewBox="0 0 100 100"
          @transition={{hash type=false}}
          @animate={{hash viewBox="100 100 200 200"}}
        />
      </template>,
    );
    await nextFrame();
    assert.strictEqual(
      byTestId('svg').getAttribute('viewBox'),
      '100 100 200 200',
    );
  });

  test("doesn't use the x attribute as the base of the x transform", async function (assert) {
    const p = trackedObject<any>({ animate: { x: 100 } });
    await render(
      <template>
        <svg>
          <motion.rect
            data-testid="rect"
            x="10"
            @animate={{p.animate}}
            @transition={{hash duration=0}}
          />
        </svg>
      </template>,
    );
    await wait(50);
    p.animate = {};
    await settled();
    await wait(50);
    await nextFrame();
    const rect = byTestId('rect');
    assert.strictEqual(rect.style.transform, 'none');
    assert.strictEqual(rect.getAttribute('x'), '10');
  });

  test('uses style as the base of an independent transform', async function (assert) {
    const p = trackedObject<any>({ animate: { x: 100 } });
    await render(
      <template>
        <svg>
          <motion.rect
            data-testid="rect"
            x="10"
            @style={{hash x=20}}
            @animate={{p.animate}}
            @transition={{hash duration=0}}
          />
        </svg>
      </template>,
    );
    await wait(50);
    p.animate = {};
    await settled();
    await wait(50);
    await nextFrame();
    assert.strictEqual(byTestId('rect').style.transform, 'translateX(20px)');
  });

  test('applies style prop changes between renders', async function (assert) {
    const p = trackedObject({ color: 'red' });
    await render(
      <template>
        <motion.svg data-testid="svg" @style={{hash backgroundColor=p.color}}>
          <motion.rect data-testid="rect" @style={{hash fill=p.color}} />
        </motion.svg>
      </template>,
    );
    assert.strictEqual(byTestId('svg').style.backgroundColor, 'red');
    assert.strictEqual(byTestId('rect').style.fill, 'red');

    p.color = 'blue';
    await settled();
    assert.strictEqual(byTestId('svg').style.backgroundColor, 'blue');
    assert.strictEqual(byTestId('rect').style.fill, 'blue');
  });

  test('removes style prop values that are no longer set', async function (assert) {
    const p = trackedObject<any>({ style: { backgroundColor: 'red' } });
    await render(
      <template><motion.svg data-testid="svg" @style={{p.style}} /></template>,
    );
    assert.strictEqual(byTestId('svg').style.backgroundColor, 'red');

    p.style = {};
    await settled();
    assert.strictEqual(byTestId('svg').style.backgroundColor, '');
  });

  test('removes style prop values when style is unset', async function (assert) {
    const p = trackedObject<any>({ style: { backgroundColor: 'red' } });
    await render(
      <template><motion.svg data-testid="svg" @style={{p.style}} /></template>,
    );
    assert.strictEqual(byTestId('svg').style.backgroundColor, 'red');

    p.style = undefined;
    await settled();
    assert.strictEqual(byTestId('svg').style.backgroundColor, '');
  });
});

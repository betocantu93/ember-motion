/**
 * Ported from motion-v
 * packages/motion/src/directive/__tests__/v-motion.test.ts (MIT).
 *
 * Vue's `v-motion` directive maps to the `{{motion}}` modifier, and
 * `createPresetDirective` to a modifier curried with `(modifier motion ...)`:
 * named args given where it's used override the preset's.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { trackedObject } from '../../../helpers/tracked-object.ts';
import { motion, MotionConfig } from 'ember-motion';
import { byTestId, wait } from '../../react/motion/-utils.ts';

module('ported(vue) | directive | {{motion}} modifier', function (hooks) {
  setupRenderingTest(hooks);

  test('applies initial styles to element', async function (assert) {
    await render(
      <template>
        <div {{motion initial=(hash opacity=0.5 y=20)}} data-testid="box"></div>
      </template>,
    );
    const el = byTestId('box');
    assert.strictEqual(el.style.opacity, '0.5');
    assert.ok(el.style.transform.includes('translateY(20px)'));
  });

  test('animates from initial to animate', async function (assert) {
    await render(
      <template>
        <div
          {{motion
            initial=(hash opacity=0)
            animate=(hash opacity=1)
            transition=(hash duration=0.05)
          }}
          data-testid="box"
        ></div>
      </template>,
    );
    const el = byTestId('box');
    assert.strictEqual(el.style.opacity, '0');
    await wait(200);
    assert.strictEqual(Number(getComputedStyle(el).opacity), 1);
  });

  test('updates state when the args change', async function (assert) {
    const p = trackedObject({ x: 0 });
    await render(
      <template>
        <div
          {{motion animate=(hash x=p.x) transition=(hash duration=0.05)}}
          data-testid="box"
        ></div>
      </template>,
    );
    p.x = 100;
    await settled();
    await wait(200);
    assert.ok(byTestId('box').style.transform.includes('translateX(100px)'));
  });

  test('cleans up on unmount', async function (assert) {
    const p = trackedObject({ show: true });
    await render(
      <template>
        {{#if p.show}}
          <div {{motion initial=(hash opacity=1)}} data-testid="box"></div>
        {{/if}}
      </template>,
    );
    assert.dom('[data-testid="box"]').exists();
    p.show = false;
    await settled();
    assert.dom('[data-testid="box"]').doesNotExist();
  });

  test('applies variant-based initial and animate', async function (assert) {
    const variants = {
      hidden: { opacity: 0, x: -50 },
      visible: { opacity: 1, x: 0 },
    };
    await render(
      <template>
        <div
          {{motion
            initial="hidden"
            animate="visible"
            variants=variants
            transition=(hash duration=0.05)
          }}
          data-testid="box"
        ></div>
      </template>,
    );
    const el = byTestId('box');
    assert.strictEqual(el.style.opacity, '0');
    assert.ok(el.style.transform.includes('translateX(-50px)'));
    await wait(200);
    assert.strictEqual(Number(getComputedStyle(el).opacity), 1);
  });

  test('starts at animate values under MotionConfig skipAnimations', async function (assert) {
    await render(
      <template>
        <MotionConfig @skipAnimations={{true}}>
          <div
            {{motion
              initial=(hash opacity=0 x=-50)
              animate=(hash opacity=1 x=0)
              transition=(hash duration=10)
            }}
            data-testid="box"
          ></div>
        </MotionConfig>
      </template>,
    );
    // Before a frame has applied the skipped animation's values
    const el = byTestId('box');
    assert.strictEqual(el.style.opacity, '1');
    assert.strictEqual(el.style.transform, 'none');
  });

  test('accepts whileHover', async function (assert) {
    await render(
      <template>
        <div {{motion whileHover=(hash scale=1.2)}} data-testid="box"></div>
      </template>,
    );
    assert.dom('[data-testid="box"]').exists();
  });

  test("doesn't write motion args to the DOM", async function (assert) {
    await render(
      <template>
        <div {{motion initial=(hash opacity=0)}} data-testid="box"></div>
      </template>,
    );
    assert.dom('[data-testid="box"]').doesNotHaveAttribute('initial');
  });
});

module(
  'ported(vue) | directive | presets with (modifier motion)',
  function (hooks) {
    setupRenderingTest(hooks);

    test('applies preset defaults', async function (assert) {
      await render(
        <template>
          {{#let
            (modifier
              motion
              initial=(hash opacity=0)
              animate=(hash opacity=1)
              transition=(hash duration=0.05)
            )
            as |fadeIn|
          }}
            <div {{fadeIn}} data-testid="box"></div>
          {{/let}}
        </template>,
      );
      const el = byTestId('box');
      assert.strictEqual(el.style.opacity, '0');
      await wait(200);
      assert.strictEqual(Number(getComputedStyle(el).opacity), 1);
    });

    test('args where it is used override preset defaults', async function (assert) {
      await render(
        <template>
          {{#let
            (modifier motion initial=(hash opacity=0) animate=(hash opacity=1))
            as |fadeIn|
          }}
            <div {{fadeIn initial=(hash opacity=0.3)}} data-testid="box"></div>
          {{/let}}
        </template>,
      );
      assert.strictEqual(byTestId('box').style.opacity, '0.3');
    });

    test('preset with transform values', async function (assert) {
      await render(
        <template>
          {{#let
            (modifier
              motion
              initial=(hash opacity=0 y=40)
              animate=(hash opacity=1 y=0)
              transition=(hash duration=0.05)
            )
            as |slideUp|
          }}
            <div {{slideUp}} data-testid="box"></div>
          {{/let}}
        </template>,
      );
      const el = byTestId('box');
      assert.strictEqual(el.style.opacity, '0');
      assert.ok(el.style.transform.includes('translateY(40px)'));
      await wait(200);
      assert.strictEqual(Number(getComputedStyle(el).opacity), 1);
    });

    test('cleans up on unmount', async function (assert) {
      const p = trackedObject({ show: true });
      await render(
        <template>
          {{#let
            (modifier motion initial=(hash opacity=0) animate=(hash opacity=1))
            as |fadeIn|
          }}
            {{#if p.show}}
              <div {{fadeIn}} data-testid="box"></div>
            {{/if}}
          {{/let}}
        </template>,
      );
      assert.dom('[data-testid="box"]').exists();
      p.show = false;
      await settled();
      assert.dom('[data-testid="box"]').doesNotExist();
    });
  },
);

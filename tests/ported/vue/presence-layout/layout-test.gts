/**
 * Ported from motion-v (MIT):
 * packages/motion/src/features/layout/__tests__/projection.test.ts
 * packages/motion/src/features/layout/__tests__/layout-parity.test.ts
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { array, hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { visualElementStore, type IProjectionNode } from 'motion-dom';
import { motion, LayoutGroup } from 'ember-motion';
import { until } from '../../react/presence-layout/-utils.ts';
import { findBlock } from '#src/-private/context.ts';
import type { LayoutGroupValue } from '#src/-private/layout-group.ts';

const projectionOf = (id: string) =>
  visualElementStore.get(document.getElementById(id)!)!
    .projection as IProjectionNode;
const el = (id: string) => document.getElementById(id)!;

module('ported | vue | projectionFeature', function (hooks) {
  setupRenderingTest(hooks);

  test('refreshes the stale root scroll cache when a layoutId node mounts', async function (assert) {
    class S {
      @tracked second = false;
    }
    const s = new S();
    await render(
      <template>
        <motion.div id="first" @layoutId="a" />
        {{#if s.second}}<motion.div id="second" @layoutId="b" />{{/if}}
      </template>,
    );
    const root = projectionOf('first').root! as unknown as {
      scroll?: { offset: { x: number; y: number } };
    };
    // Simulate a stale scroll cache left over from a previous page.
    (root as { scroll?: unknown }).scroll = {
      animationId: Number.NaN,
      phase: 'measure',
      isRoot: true,
      wasRoot: true,
      offset: { x: 0, y: 0 },
    } as never;
    // The test container is fixed, so make the page itself scrollable.
    const spacer = document.createElement('div');
    spacer.style.height = '5000px';
    document.body.appendChild(spacer);
    document.documentElement.scrollTop = 200;
    const scrolled = document.documentElement.scrollTop;

    s.second = true;
    await settled();
    assert.true(scrolled > 0, 'the page scrolled');
    assert.strictEqual(root.scroll?.offset.y, scrolled);
    document.documentElement.scrollTop = 0;
    spacer.remove();
  });

  test('passes layoutAnchor to the projection options', async function (assert) {
    await render(
      <template>
        <motion.div
          id="anchored"
          @layout={{true}}
          @layoutAnchor={{hash x=0.5 y=0.5}}
        />
      </template>,
    );
    assert.deepEqual(projectionOf('anchored').options.layoutAnchor, {
      x: 0.5,
      y: 0.5,
    });
  });

  test('passes layoutAnchor false through to the projection options', async function (assert) {
    await render(
      <template>
        <motion.div id="no-anchor" @layout={{true}} @layoutAnchor={{false}} />
      </template>,
    );
    assert.false(projectionOf('no-anchor').options.layoutAnchor);
  });

  test('keeps layoutAnchor undefined when the prop is absent', async function (assert) {
    await render(
      <template><motion.div id="default-anchor" @layout={{true}} /></template>,
    );
    assert.strictEqual(
      projectionOf('default-anchor').options.layoutAnchor,
      undefined,
    );
  });
});

module('ported | vue | layout parity', function (hooks) {
  setupRenderingTest(hooks);

  test('skips initial only when a layoutId takeover has an initial and an existing lead', async function (assert) {
    await render(
      <template>
        <motion.div
          @layoutId="shared"
          @initial={{false}}
          @animate={{hash opacity=1}}
        />
      </template>,
    );
    await render(
      <template>
        <motion.div
          @layoutId="shared"
          @initial={{false}}
          @animate={{hash opacity=1}}
        />
        <motion.div
          id="takeover"
          @layoutId="shared"
          @initial={{hash opacity=0}}
          @animate={{hash opacity=1}}
          @transition={{hash duration=10}}
        />
        <motion.div
          id="entering"
          @layoutId="entering"
          @initial={{hash opacity=0}}
          @animate={{hash opacity=1}}
          @transition={{hash duration=10}}
        />
      </template>,
    );
    assert.strictEqual(el('takeover').style.opacity, '1');
    assert.strictEqual(el('entering').style.opacity, '0');
  });

  test('restores default values after a takeover without initial', async function (assert) {
    class S {
      @tracked step = 0;
      get key() {
        return this.step === 0 ? 'a' : 'b';
      }
      get animate() {
        return this.step === 1 ? { scale: 2 } : {};
      }
    }
    const s = new S();
    await render(
      <template>
        {{#each (array s.key) key="@identity"}}
          <motion.div
            id="box"
            style="width: 100px; height: 100px"
            @layoutId="box"
            @animate={{s.animate}}
            @transition={{hash type=false}}
          />
        {{/each}}
      </template>,
    );
    s.step = 1;
    await settled();
    // With a projection node, Motion writes the scale as `scale(2, 2)`.
    await until(() => /^scale\(2(, 2)?\)$/.test(el('box').style.transform));
    s.step = 2;
    await settled();
    await until(() => el('box').style.transform === 'none');
    assert.strictEqual(el('box').style.transform, 'none');
  });

  test('syncs LayoutGroup membership when layout options change', async function (assert) {
    class S {
      @tracked layout = false;
      @tracked layoutId: string | undefined = undefined;
    }
    const s = new S();
    await render(
      <template>
        <LayoutGroup><motion.div
            id="box"
            @layout={{s.layout}}
            @layoutId={{s.layoutId}}
          /></LayoutGroup>
      </template>,
    );
    const group = findBlock<LayoutGroupValue>(el('box'), 'layoutGroup')!.value
      .group!;
    const added: unknown[] = [];
    const removed: unknown[] = [];
    const { add, remove } = group;
    group.add = (node) => (added.push(node), add.call(group, node));
    group.remove = (node) => (removed.push(node), remove.call(group, node));

    assert.strictEqual(added.length, 0);
    assert.notOk(visualElementStore.get(el('box'))!.projection);

    s.layout = true;
    await settled();
    const projection = projectionOf('box');
    assert.strictEqual(added.length, 1);
    assert.strictEqual(added[0], projection);
    assert.true(projection.options.layout);

    s.layout = false;
    await settled();
    assert.strictEqual(removed.length, 1);
    assert.strictEqual(removed[0], projection);

    s.layoutId = 'shared';
    await settled();
    assert.strictEqual(added.length, 2);

    s.layoutId = undefined;
    await settled();
    assert.strictEqual(removed.length, 2);
  });
});

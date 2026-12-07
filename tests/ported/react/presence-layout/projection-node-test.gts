/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/motion/__tests__/projection-node.test.tsx
 * packages/framer-motion/src/projection/__tests__/layout-clock.test.tsx
 *
 * layout-clock mocked getBoundingClientRect and stepped frames by hand;
 * here the boxes really move (margin-left) and time is real.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import {
  HTMLProjectionNode,
  rootProjectionNode,
  visualElementStore,
  type IProjectionNode,
} from 'motion-dom';
import { motion, createRef } from 'ember-motion';
import { nextFrame, setupUnscaledContainer, until, wait } from './-utils.ts';

const projectionOf = (element: Element | null) =>
  visualElementStore.get(element!)?.projection as IProjectionNode | undefined;
const el = (id: string) => document.getElementById(id)!;

module('ported | react | projection node creation', function (hooks) {
  setupRenderingTest(hooks);

  test('creates the projection node on a later render once it needs one', async function (assert) {
    // React: once LazyMotion loads the layout features. Ember: once the
    // element gains `layout`.
    class S {
      @tracked layout = false;
    }
    const s = new S();
    await render(
      <template><motion.div id="box" @layout={{s.layout}} /></template>,
    );
    const visualElement = visualElementStore.get(el('box'))!;
    assert.ok(visualElement);
    assert.strictEqual(visualElement.projection, undefined);

    s.layout = true;
    await settled();
    assert.strictEqual(visualElementStore.get(el('box')), visualElement);
    assert.true(visualElement.projection instanceof HTMLProjectionNode);
    assert.true(visualElement.projection!.options.layout);
  });

  test('builds the projection tree', async function (assert) {
    await render(
      <template>
        <motion.div id="parent" @layout={{true}}>
          <motion.div id="child" @layout="position" />
        </motion.div>
      </template>,
    );
    const parent = projectionOf(el('parent'))!;
    const child = projectionOf(el('child'))!;
    assert.strictEqual(parent.instance, el('parent'));
    assert.strictEqual(child.parent, parent);
    assert.strictEqual(parent.parent, rootProjectionNode.current);
    assert.strictEqual(parent.options.animationType, 'both');
    assert.strictEqual(child.options.animationType, 'position');
  });

  test('passes layout and drag props to the projection node', async function (assert) {
    const constraints = createRef<HTMLDivElement>();
    await render(
      <template>
        <motion.div {{constraints}}>
          <motion.div
            id="box"
            @layoutId="box"
            @layout="size"
            @layoutScroll={{true}}
            @layoutRoot={{true}}
            @layoutAnchor={{hash x=0.5 y=0}}
            @layoutCrossfade={{false}}
            @dragConstraints={{constraints}}
          />
          <motion.div id="plain" @layout={{true}} />
          <motion.div id="drag" @drag="x" />
        </motion.div>
      </template>,
    );
    const box = projectionOf(el('box'))!;
    const { options } = box;
    assert.strictEqual(options.layoutId, 'box');
    assert.strictEqual(options.layout, 'size');
    assert.strictEqual(options.animationType, 'size');
    assert.true(options.alwaysMeasureLayout);
    assert.false(options.crossfade);
    assert.true(options.layoutScroll);
    assert.true(options.layoutRoot);
    assert.deepEqual(options.layoutAnchor, { x: 0.5, y: 0 });
    assert.strictEqual(
      options.visualElement,
      visualElementStore.get(el('box')),
    );

    assert.notOk(projectionOf(el('plain'))!.options.alwaysMeasureLayout);
    assert.true(projectionOf(el('drag'))!.options.alwaysMeasureLayout);
  });

  test('skips parents that are not motion elements', async function (assert) {
    // React's MotionFragment and data-framer-portal-id parts have no Ember
    // equivalent (see PORTING-NOTES).
    await render(
      <template>
        <motion.div id="parent" @layout={{true}}>
          <div><motion.div id="child" @layout={{true}} /></div>
        </motion.div>
      </template>,
    );
    const parent = projectionOf(el('parent'))!;
    assert.strictEqual(projectionOf(el('child'))!.parent, parent);
  });
});

class Toggle {
  @tracked moved = 0;
  toggle = () => this.moved++;
  get style() {
    return this.moved % 2 === 1 ? 'margin-left: 200px' : 'margin-left: 0px';
  }
}

const translateX = (id: string) =>
  parseFloat(el(id).style.transform.split('(')[1] || '0');

module('ported | react | layout animation clocks', function (hooks) {
  setupRenderingTest(hooks);
  setupUnscaledContainer(hooks);

  test('layout animations that start in one frame complete by themselves', async function (assert) {
    const a = new Toggle();
    const b = new Toggle();
    const started = { a: 0, b: 0 };
    const completed = { a: 0, b: 0 };
    const startA = () => started.a++;
    const startB = () => started.b++;
    const completeA = () => completed.a++;
    const completeB = () => completed.b++;
    const short = { layout: { duration: 0.2, ease: 'linear' } };
    const long = { layout: { duration: 1, ease: 'linear' } };
    await render(
      <template>
        <motion.div
          id="a"
          style={{a.style}}
          class="box"
          @layout={{true}}
          @layoutDependency={{a.moved}}
          @transition={{short}}
          @onLayoutAnimationStart={{startA}}
          @onLayoutAnimationComplete={{completeA}}
        />
        <motion.div
          id="b"
          style={{b.style}}
          class="box"
          @layout={{true}}
          @layoutDependency={{b.moved}}
          @transition={{long}}
          @onLayoutAnimationStart={{startB}}
          @onLayoutAnimationComplete={{completeB}}
        />
      </template>,
    );
    await wait(50);

    a.toggle();
    b.toggle();
    await settled();
    await nextFrame();
    await nextFrame();

    const animA = projectionOf(el('a'))!.currentAnimation as unknown as {
      parent?: unknown;
    };
    const animB = projectionOf(el('b'))!.currentAnimation as unknown as {
      parent?: unknown;
      state: string;
    };
    assert.notStrictEqual(animA, animB);
    assert.strictEqual(animA.parent, animB.parent, 'share a clock');
    assert.deepEqual(started, { a: 1, b: 1 });

    await until(() => completed.a === 1);
    await wait(50);
    assert.deepEqual(completed, { a: 1, b: 0 });
    assert.strictEqual(projectionOf(el('a'))!.currentAnimation, undefined);
    assert.strictEqual(animB.state, 'running');
    assert.true(translateX('b') < -50, String(translateX('b')));

    await until(() => completed.b === 1);
    assert.deepEqual(completed, { a: 1, b: 1 });
    assert.deepEqual(started, { a: 1, b: 1 });
  });

  test('interrupting one layout animation leaves the others on its clock', async function (assert) {
    const a = new Toggle();
    const b = new Toggle();
    const completed = { a: 0, b: 0 };
    const completeA = () => completed.a++;
    const completeB = () => completed.b++;
    const transition = { layout: { duration: 1, ease: 'linear' } };
    await render(
      <template>
        <motion.div
          id="a"
          style={{a.style}}
          @layout={{true}}
          @layoutDependency={{a.moved}}
          @transition={{transition}}
          @onLayoutAnimationComplete={{completeA}}
        />
        <motion.div
          id="b"
          style={{b.style}}
          @layout={{true}}
          @layoutDependency={{b.moved}}
          @transition={{transition}}
          @onLayoutAnimationComplete={{completeB}}
        />
      </template>,
    );
    await wait(50);

    a.toggle();
    b.toggle();
    await settled();
    // Wait on progress rather than wall-clock time, which a busy CPU skews. b's box narrows as it moves, so its centre
    // (what the transform measures) starts 100px back, not 200: wait until it's a quarter of the way, so that a has
    // moved too and turning it back starts an animation of its own.
    await until(() => {
      const x = translateX('b');
      return projectionOf(el('b'))?.currentAnimation && x < 0 && x > -75;
    });
    const animB = projectionOf(el('b'))!.currentAnimation as unknown as {
      parent?: unknown;
      state: string;
    };
    const halfway = translateX('b');
    assert.true(halfway < -50 && halfway > -150, String(halfway));

    // a turns back, on a clock of its own.
    a.toggle();
    await settled();
    await nextFrame();
    await nextFrame();
    const animA = projectionOf(el('a'))!.currentAnimation as unknown as {
      parent?: unknown;
    };
    assert.notStrictEqual(animA.parent, animB.parent);
    assert.strictEqual(animB.state, 'running');
    await until(() => translateX('b') > halfway);
    assert.true(translateX('b') > halfway);

    await until(() => completed.b === 1);
    assert.strictEqual(completed.a, 0);
    assert.strictEqual(translateX('b'), 0);
  });
});

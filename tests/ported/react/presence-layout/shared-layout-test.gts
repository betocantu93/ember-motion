/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/projection/__tests__/shared-layout-initial.test.tsx
 * packages/framer-motion/src/projection/__tests__/shared-layout-snapshot-before-commit.test.tsx
 * packages/framer-motion/src/projection/__tests__/shared-layout-unmount-leak.test.tsx
 *
 * Mocked getBoundingClientRect layouts are replaced by real layout.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { run } from '@ember/runloop';
import { array, hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import Component from '@glimmer/component';
import {
  visualElementStore,
  type IProjectionNode,
  type NodeStack,
} from 'motion-dom';
import { motion } from 'ember-motion';
import { frames, nextFrame, setupUnscaledContainer } from './-utils.ts';

const transition = { duration: 10, ease: 'linear' } as const;
const getNode = (element: Element) =>
  visualElementStore.get(element)!.projection as IProjectionNode;
const el = (id: string) => document.getElementById(id)!;
const opacityOf = (id: string) => Number(el(id).style.opacity);
const ownOpacity = (id: string) => {
  const visualElement = visualElementStore.get(el(id))!;
  return (visualElement.getValue('opacity')?.get() ??
    visualElement.latestValues.opacity) as number;
};
const settle = () => frames(2);
const eq = (a: unknown, b: unknown) => a === b;
const concat = (...parts: unknown[]) => parts.join('');

class Active {
  @tracked active: number | undefined = 0;
}

// jsdom gives every box zero size, so React's takeover has no layout delta
// to animate. Stacking the tabs keeps it that way with real layout.

module(
  'ported | react | layoutId takeover and initial (#2362)',
  function (hooks) {
    setupRenderingTest(hooks);

    async function renderTabs(s: Active, parentIsMotion = false) {
      if (parentIsMotion) {
        await render(
          <template>
            {{#each (array 0 1) as |index|}}
              <motion.div
                style="position: absolute; top: 0; left: 0; width: 100px; height: 20px"
              >
                {{#if (eq s.active index)}}
                  <motion.div
                    id={{concat "underline-" index}}
                    @layoutId="underline"
                    @initial={{hash opacity=0}}
                    @animate={{hash opacity=1}}
                    @transition={{transition}}
                  />
                {{/if}}
              </motion.div>
            {{/each}}
          </template>,
        );
      } else {
        await render(
          <template>
            {{#each (array 0 1) as |index|}}
              <div
                style="position: absolute; top: 0; left: 0; width: 100px; height: 20px"
              >
                {{#if (eq s.active index)}}
                  <motion.div
                    id={{concat "underline-" index}}
                    @layoutId="underline"
                    @initial={{hash opacity=0}}
                    @animate={{hash opacity=1}}
                    @transition={{transition}}
                  />
                {{/if}}
              </div>
            {{/each}}
          </template>,
        );
      }
    }

    test('first mount runs its initial animation', async function (assert) {
      const s = new Active();
      await renderTabs(s);
      assert.true(
        opacityOf('underline-0') < 0.01,
        el('underline-0').style.opacity,
      );
      await settle();
      // A linear 10s fade: still near the start.
      assert.true(getComputedStyle(el('underline-0')).opacity < '0.5');
    });

    test("element taking over a layoutId doesn't replay its initial animation", async function (assert) {
      const s = new Active();
      await renderTabs(s);
      await settle();
      run(() => (s.active = 1));
      assert.strictEqual(el('underline-1').style.opacity, '1');
      await settle();
      // The shared layout animation mixes the rendered opacity from the old
      // lead's (jsdom never animates it), so check the element's own value:
      // it isn't replaying initial={{ opacity: 0 }}.
      assert.strictEqual(ownOpacity('underline-1'), 1);
    });

    test("element taking over a layoutId inside a mounted motion parent doesn't replay its initial animation", async function (assert) {
      const s = new Active();
      await renderTabs(s, true);
      await settle();
      run(() => (s.active = 1));
      assert.strictEqual(el('underline-1').style.opacity, '1');
      await settle();
      // The shared layout animation mixes the rendered opacity from the old
      // lead's (jsdom never animates it), so check the element's own value:
      // it isn't replaying initial={{ opacity: 0 }}.
      assert.strictEqual(ownOpacity('underline-1'), 1);
    });

    test('runs initial animation when the previous element has already gone', async function (assert) {
      const s = new Active();
      await renderTabs(s);
      await settle();
      s.active = undefined;
      await settled();
      await settle();
      run(() => (s.active = 1));
      assert.true(
        opacityOf('underline-1') < 0.01,
        el('underline-1').style.opacity,
      );
      await settle();
      assert.true(getComputedStyle(el('underline-1')).opacity < '0.5');
    });

    test('variant children of an element taking over start at their animate state', async function (assert) {
      const variants = { hidden: { opacity: 0 }, visible: { opacity: 1 } };
      const s = new Active();
      await render(
        <template>
          {{#each (array 0 1) as |index|}}
            {{#if (eq s.active index)}}
              <motion.div
                @layoutId="box"
                @initial="hidden"
                @animate="visible"
                @variants={{variants}}
                @transition={{transition}}
              >
                <motion.div
                  id={{concat "child-" index}}
                  @variants={{variants}}
                  @transition={{transition}}
                />
              </motion.div>
            {{/if}}
          {{/each}}
        </template>,
      );
      await settle();
      s.active = 1;
      await settled();
      await settle();
      assert.strictEqual(el('child-1').style.opacity, '1');
    });

    test('element taking over a layoutId without initial keeps its default values', async function (assert) {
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
              @layoutId="box"
              @animate={{s.animate}}
              @transition={{hash type=false}}
            />
          {{/each}}
        </template>,
      );
      await settle();
      s.step = 1;
      await settled();
      await settle();
      s.step = 2;
      await settled();
      await settle();
      assert.strictEqual(el('box').style.transform, 'none');
    });
  },
);

module(
  'ported | react | layoutId swap snapshots the outgoing element before the DOM changes (#2514)',
  function (hooks) {
    setupRenderingTest(hooks);
    setupUnscaledContainer(hooks);

    test('animates from where the outgoing element was on screen', async function (assert) {
      const itemTransition = {
        type: 'tween',
        ease: 'linear',
        duration: 10,
      } as const;
      class S {
        @tracked selected = 0;
        get contentStyle() {
          return `height: ${(this.selected + 1) * 100}px`;
        }
      }
      const s = new S();
      // #content comes first and its height pushes the nav down. Each item is
      // 52px tall, and the indicator is a 4px bar along the bottom of its item.
      await render(
        <template>
          <div>
            <div id="content" style={{s.contentStyle}}></div>
            {{#each (array 0 1 2) as |index|}}
              <div style="height: 52px; position: relative">
                {{#if (eq s.selected index)}}
                  <motion.div
                    id="indicator"
                    style="position: absolute; bottom: 0; left: 0; width: 100px; height: 4px"
                    @layoutId="indicator"
                    @transition={{itemTransition}}
                  />
                {{/if}}
              </div>
            {{/each}}
          </div>
        </template>,
      );
      await settle();
      const scale =
        el('content').getBoundingClientRect().height /
        el('content').offsetHeight;
      const visualTop = () =>
        el('indicator').getBoundingClientRect().top / scale;
      const from = visualTop();
      const top =
        el('content').parentElement!.getBoundingClientRect().top / scale;
      assert.true(Math.abs(from - top - (100 + 52 - 4)) < 1, `${from - top}`);

      s.selected = 2;
      await settled();
      await settle();
      assert.true(
        Math.abs(visualTop() - from) < 5,
        `${visualTop()} vs ${from}`,
      );
    });
  },
);

let itemId = 0;
class Item extends Component {
  id = `item-${itemId++}`;
  <template><motion.div @layoutId={{this.id}} /></template>
}

module(
  'ported | react | shared layout stacks are released on unmount (#3940)',
  function (hooks) {
    setupRenderingTest(hooks);

    test("unique layoutIds don't accumulate in the root's sharedNodes", async function (assert) {
      class S {
        @tracked count = 0;
        get items() {
          return Array.from({ length: this.count }, (_, i) => i);
        }
      }
      const s = new S();
      await render(
        <template>
          <motion.div id="anchor" @layout={{true}} />
          {{#each s.items}}<Item />{{/each}}
        </template>,
      );
      const root = getNode(el('anchor')).root!;
      const initialSize = root.sharedNodes.size;

      for (let cycle = 0; cycle < 3; cycle++) {
        s.count = 5;
        await settled();
        await settle();
        assert.strictEqual(root.sharedNodes.size, initialSize + 5);

        s.count = 0;
        await settled();
        await settle();
      }
      assert.strictEqual(root.sharedNodes.size, initialSize);
    });

    test("unmounted nodes aren't retained as a stack's lead", async function (assert) {
      class S {
        @tracked show = true;
      }
      const s = new S();
      await render(
        <template>
          {{#if s.show}}<motion.div id="box" @layoutId="box" />{{else}}<div
            ></div>{{/if}}
        </template>,
      );
      const node = getNode(el('box'));
      const root = node.root!;
      s.show = false;
      await settled();
      await settle();
      assert.strictEqual(node.instance, undefined);
      const isRetained = [...root.sharedNodes.values()].some(
        (stack: NodeStack) => stack.lead === node || stack.prevLead === node,
      );
      assert.false(isRetained);
    });

    test('a same-commit layoutId swap still hands off to the new element', async function (assert) {
      const s = new Active();
      await render(
        <template>
          {{#each (array 0 1) as |index|}}
            <div>{{#if (eq s.active index)}}<motion.div
                  id={{concat "highlight-" index}}
                  @layoutId="highlight"
                />{{/if}}</div>
          {{/each}}
        </template>,
      );
      await settle();
      const prevNode = getNode(el('highlight-0'));
      const root = prevNode.root!;

      run(() => (s.active = 1));
      const nextNode = getNode(el('highlight-1'));
      const stack = root.sharedNodes.get('highlight')!;
      assert.strictEqual(stack.lead, nextNode);
      assert.strictEqual(stack.prevLead, prevNode);
      assert.strictEqual(nextNode.resumeFrom, prevNode);

      await settle();
      assert.strictEqual(root.sharedNodes.get('highlight'), stack);
      assert.deepEqual(stack.members, [nextNode]);

      s.active = -1;
      await settled();
      await settle();
      assert.false(root.sharedNodes.has('highlight'));
    });

    test('a layoutId mounted after its stack was released starts a fresh stack', async function (assert) {
      class S {
        @tracked show = true;
      }
      const s = new S();
      await render(
        <template>
          <motion.div id="anchor" @layout={{true}} />
          {{#if s.show}}<motion.div
              id="remounted"
              @layoutId="remounted"
            />{{/if}}
        </template>,
      );
      const root = getNode(el('anchor')).root!;
      await settle();

      s.show = false;
      await settled();
      await settle();
      assert.false(root.sharedNodes.has('remounted'));

      run(() => (s.show = true));
      const node = getNode(el('remounted'));
      const stack = root.sharedNodes.get('remounted')!;
      assert.deepEqual(stack.members, [node]);
      assert.strictEqual(stack.lead, node);
      assert.strictEqual(stack.prevLead, undefined);
      await nextFrame();
    });
  },
);

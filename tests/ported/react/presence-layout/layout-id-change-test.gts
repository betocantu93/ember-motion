/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/projection/__tests__/layout-id-change.test.tsx
 *
 * #1411: a motion component's layoutId can change after it mounts. The
 * projection node must leave its old layoutId's stack and join the new one.
 *
 * The gallery tests mocked getBoundingClientRect from data attributes; here
 * the boxes are real, absolutely positioned elements.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { run } from '@ember/runloop';
import { array } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { visualElementStore, type IProjectionNode } from 'motion-dom';
import { motion, AnimatePresence, LayoutGroup } from 'ember-motion';
import { frames, nextFrame } from './-utils.ts';

const getNode = (element: Element) =>
  visualElementStore.get(element)!.projection as IProjectionNode;
const el = (id: string) => document.getElementById(id)!;

module(
  'ported | react | changing layoutId after mount (#1411)',
  function (hooks) {
    setupRenderingTest(hooks);

    test("moves the node to the new layoutId's stack", async function (assert) {
      class S {
        @tracked id = 'initial';
      }
      const s = new S();
      await render(
        <template><motion.div id="box" @layoutId={{s.id}} /></template>,
      );
      const node = getNode(el('box'));
      const { sharedNodes } = node.root!;
      assert.true(sharedNodes.get('initial')!.lead === node);

      s.id = 'shared';
      await settled();
      await nextFrame();

      assert.true(node.getStack() === sharedNodes.get('shared'));
      assert.true(node.getStack()!.lead === node);
      assert.false((sharedNodes.get('initial')?.members ?? []).includes(node));
    });

    test('can add and remove a layoutId', async function (assert) {
      class S {
        @tracked id: string | undefined = undefined;
      }
      const s = new S();
      await render(
        <template>
          <motion.div id="box" @layout={{true}} @layoutId={{s.id}} />
        </template>,
      );
      const node = getNode(el('box'));
      const { sharedNodes } = node.root!;

      s.id = 'added';
      await settled();
      await nextFrame();
      assert.true(sharedNodes.get('added')!.lead === node);

      s.id = undefined;
      await settled();
      await nextFrame();
      assert.false((sharedNodes.get('added')?.members ?? []).includes(node));
    });

    for (const layoutDependency of [undefined, 1]) {
      test(`takes over the new layoutId's lead instantly (layoutDependency ${layoutDependency})`, async function (assert) {
        class S {
          @tracked id = 'initial';
        }
        const s = new S();
        await render(
          <template>
            <motion.div id="a" @layoutId={{s.id}} />
            <motion.div
              id="b"
              @layoutId="shared"
              @layoutDependency={{layoutDependency}}
            />
          </template>,
        );
        const nodeA = getNode(el('a'));
        const nodeB = getNode(el('b'));
        await nextFrame();
        assert.true(nodeB.getStack()!.lead === nodeB);

        s.id = 'shared';
        await settled();

        const stack = nodeA.root!.sharedNodes.get('shared')!;
        assert.true(stack.lead === nodeA);
        assert.true(stack.prevLead === nodeB);
        assert.strictEqual(nodeA.resumeFrom, undefined);

        await nextFrame();
        assert.strictEqual(nodeA.currentAnimation, undefined);
        assert.notStrictEqual(el('a').style.visibility, 'hidden');
        assert.strictEqual(el('b').style.visibility, 'hidden');
      });
    }

    test('keeps layoutAnchor in sync', async function (assert) {
      class S {
        @tracked anchor = { x: 0, y: 0 };
      }
      const s = new S();
      await render(
        <template>
          <motion.div id="box" @layout={{true}} @layoutAnchor={{s.anchor}} />
        </template>,
      );
      const node = getNode(el('box'));
      assert.deepEqual(node.options.layoutAnchor, { x: 0, y: 0 });
      s.anchor = { x: 1, y: 1 };
      await settled();
      assert.deepEqual(node.options.layoutAnchor, { x: 1, y: 1 });
    });

    test('namespaces the new layoutId by its LayoutGroup', async function (assert) {
      class S {
        @tracked id = 'a';
      }
      const s = new S();
      await render(
        <template>
          <LayoutGroup @id="group"><motion.div
              id="box"
              @layoutId={{s.id}}
            /></LayoutGroup>
        </template>,
      );
      const node = getNode(el('box'));
      const { sharedNodes } = node.root!;
      s.id = 'b';
      await settled();
      await nextFrame();
      assert.true(sharedNodes.get('group-b')?.lead === node);
      assert.false((sharedNodes.get('group-a')?.members ?? []).includes(node));
    });

    for (const [from, to] of [
      ['a', 'b'],
      ['b', 'a'],
    ] as const) {
      test(`keeps an element visible after its layoutId moves to another (${from} to ${to})`, async function (assert) {
        class S {
          @tracked selected: string = from;
          @tracked other: string | undefined = undefined;
        }
        const s = new S();
        const layoutIdFor = (id: string, selected: string, other?: string) =>
          selected === id ? 'selected' : other;
        await render(
          <template>
            {{#each (array "a" "b") as |id|}}
              <motion.div
                id={{id}}
                @layout={{true}}
                @layoutCrossfade={{false}}
                @layoutId={{layoutIdFor id s.selected s.other}}
              />
            {{/each}}
          </template>,
        );
        const prev = el(from);

        s.selected = to;
        await settled();
        await nextFrame();
        const visible = [prev.style.visibility];

        s.selected = from;
        await settled();
        await nextFrame();
        s.selected = to;
        s.other = 'other';
        await settled();
        await nextFrame();
        visible.push(prev.style.visibility);

        assert.false(visible.includes('hidden'), visible.join());
      });
    }

    test('joins and leaves a stack without the layout prop', async function (assert) {
      // ember-motion only creates a projection node once an element needs
      // one, so the node is read after it joins.
      class S {
        @tracked id: string | undefined = undefined;
      }
      const s = new S();
      await render(
        <template><motion.div id="box" @layoutId={{s.id}} /></template>,
      );

      s.id = 'joined';
      await settled();
      await nextFrame();
      const node = getNode(el('box'));
      const { sharedNodes } = node.root!;
      assert.true(sharedNodes.get('joined')?.lead === node);

      s.id = undefined;
      await settled();
      await nextFrame();
      assert.false((sharedNodes.get('joined')?.members ?? []).includes(node));
    });

    for (const [from, to, layout] of [
      ['a', 'b', true],
      ['b', 'a', true],
      ['a', 'b', undefined],
      ['b', 'a', undefined],
    ] as const) {
      test(`animates the layoutId from ${from} to ${to} (layout ${layout})`, async function (assert) {
        class S {
          @tracked selected: string = from;
        }
        const s = new S();
        const layoutIdFor = (id: string, selected: string) =>
          selected === id ? 'underline' : undefined;
        await render(
          <template>
            {{#each (array "a" "b") as |id|}}
              <motion.div
                id={{id}}
                @layout={{layout}}
                @layoutId={{layoutIdFor id s.selected}}
              />
            {{/each}}
          </template>,
        );
        await nextFrame();
        const prev = getNode(el(from));

        // Render synchronously and check before Motion's microtask update
        // runs, as React's test does straight after rerender().
        run(() => (s.selected = to));
        const next = getNode(el(to));

        assert.true(next.getStack()?.lead === next, 'next leads');
        assert.true(next.resumeFrom === prev, 'resumes from prev');
        await settled();

        await nextFrame();
        assert.notStrictEqual(el('a').style.visibility, 'hidden');
        assert.notStrictEqual(el('b').style.visibility, 'hidden');
        assert.notStrictEqual(el(from).style.opacity, '0');
      });
    }
  },
);

/**
 * A gallery: thumbnails "one" and "two" each have their own layoutId, and a
 * persistent, open detail card has layoutId={open}.
 */
const transition = { type: 'tween', ease: 'linear', duration: 10 } as const;
const boxStyle = {
  one: 'position: absolute; left: 0; top: 0; width: 100px; height: 50px',
  two: 'position: absolute; left: 200px; top: 0; width: 100px; height: 50px',
  card: 'position: absolute; left: 50px; top: 200px; width: 400px; height: 300px',
};

type Box = { x: { min: number; max: number }; y: { min: number; max: number } };
const near = (a: Box, b: Box) =>
  Math.abs(a.x.min - b.x.min) < 1 &&
  Math.abs(a.x.max - b.x.max) < 1 &&
  Math.abs(a.y.min - b.y.min) < 1 &&
  Math.abs(a.y.max - b.y.max) < 1;

/** The element's layout box, in the coordinates projection measures in. */
function layoutBox(element: HTMLElement): Box {
  const { left, top, right, bottom } = element.getBoundingClientRect();
  return {
    x: { min: left + window.scrollX, max: right + window.scrollX },
    y: { min: top + window.scrollY, max: bottom + window.scrollY },
  };
}

module(
  "ported | react | changing an open card's layoutId (#1411)",
  function (hooks) {
    setupRenderingTest(hooks);

    async function openThenChange() {
      class S {
        @tracked open: string | undefined = undefined;
      }
      const s = new S();
      await render(
        <template>
          <div style="position: relative; height: 600px">
            <motion.div
              id="one"
              style={{boxStyle.one}}
              @layoutId="one"
              @transition={{transition}}
            />
            <motion.div
              id="two"
              style={{boxStyle.two}}
              @layoutId="two"
              @transition={{transition}}
            />
            {{#if s.open}}
              <motion.div
                id="card"
                style={{boxStyle.card}}
                @layoutId={{s.open}}
                @transition={{transition}}
              />
            {{/if}}
          </div>
        </template>,
      );
      await nextFrame();
      s.open = 'one';
      await settled();
      await frames(2);

      const one = getNode(el('one'));
      const card = getNode(el('card'));
      // The card grows out of thumbnail one. Finish that.
      const growing = Boolean(card.currentAnimation);
      card.currentAnimation?.complete();
      await nextFrame();
      const cardBox = layoutBox(el('card'));

      const snapshots: Record<string, { measuredBox: Box }> = {};
      for (const id of ['one', 'card']) {
        getNode(el(id)).addEventListener('didUpdate', (({
          snapshot,
        }: {
          snapshot: { measuredBox: Box };
        }) => {
          snapshots[id] = snapshot;
        }) as never);
      }

      s.open = 'two';
      await settled();
      await frames(2);

      return {
        one,
        two: getNode(el('two')),
        card,
        snapshots,
        cardBox,
        growing,
      };
    }

    test("the old thumbnail resumes from the card's box", async function (assert) {
      const { one, snapshots, cardBox, growing } = await openThenChange();
      assert.true(growing, 'the card animated from thumbnail one');
      assert.true(one.isLead());
      assert.true(
        near(snapshots.one!.measuredBox, cardBox),
        JSON.stringify(snapshots.one?.measuredBox),
      );
    });

    test('the card switches instantly and the new thumbnail is hidden', async function (assert) {
      const { two, card, snapshots, cardBox } = await openThenChange();
      assert.true(card.getStack()!.lead === card);
      assert.true(two.getStack() === card.getStack());
      assert.true(near(snapshots.card!.measuredBox, cardBox));
      assert.strictEqual(card.currentAnimation, undefined);
      assert.notStrictEqual(el('card').style.visibility, 'hidden');
      assert.notStrictEqual(el('card').style.opacity, '0');
      assert.strictEqual(el('two').style.visibility, 'hidden');
    });

    for (const layout of [undefined, true]) {
      test(`takes a layoutId back from an exiting element (layout ${layout})`, async function (assert) {
        class S {
          @tracked open = false;
        }
        const s = new S();
        const heroUnlessOpen = (open: boolean) => (open ? undefined : 'hero');
        await render(
          <template>
            <div style="position: relative; height: 600px">
              <motion.div
                id="one"
                style={{boxStyle.one}}
                @layout={{layout}}
                @layoutId={{heroUnlessOpen s.open}}
                @transition={{transition}}
              />
              <AnimatePresence>
                {{#if s.open}}
                  <motion.div
                    id="card"
                    style={{boxStyle.card}}
                    @layoutId="hero"
                    @transition={{transition}}
                  />
                {{/if}}
              </AnimatePresence>
            </div>
          </template>,
        );
        await nextFrame();
        s.open = true;
        await settled();
        await nextFrame();
        getNode(el('card')).currentAnimation?.complete();
        await nextFrame();

        const card = el('card');
        s.open = false;
        await settled();
        await frames(2);

        assert.ok(getNode(el('one')).currentAnimation);
        assert.notStrictEqual(card.style.visibility, 'hidden');
      });
    }

    for (const layoutCrossfade of [undefined, false]) {
      test(`shows a follower again once it loses its layoutId (crossfade ${layoutCrossfade})`, async function (assert) {
        class S {
          @tracked id: string | undefined = 'x';
          @tracked open = false;
        }
        const s = new S();
        await render(
          <template>
            <div style="position: relative; height: 600px">
              <motion.div
                id="one"
                style={{boxStyle.one}}
                @layoutId={{s.id}}
                @layoutCrossfade={{layoutCrossfade}}
                @transition={{transition}}
              />
              {{#if s.open}}
                <motion.div
                  id="card"
                  style={{boxStyle.card}}
                  @layoutId="x"
                  @layoutCrossfade={{layoutCrossfade}}
                  @transition={{transition}}
                />
              {{/if}}
            </div>
          </template>,
        );
        await nextFrame();
        s.open = true;
        await settled();
        await nextFrame();
        getNode(el('card')).currentAnimation?.complete();
        await nextFrame();

        s.id = undefined;
        await settled();
        await nextFrame();
        s.open = false;
        await settled();
        await nextFrame();

        const { style } = el('one');
        assert.notStrictEqual(style.visibility, 'hidden');
        assert.notStrictEqual(style.opacity, '0');
        assert.notStrictEqual(style.pointerEvents, 'none');
      });
    }
  },
);

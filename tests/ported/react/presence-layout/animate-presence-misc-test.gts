/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/components/AnimatePresence/__tests__/
 *   inert.test.tsx
 *   mount-while-exiting.test.tsx
 *   on-exit-complete-timing.test.tsx
 *   pop-child-container-move.test.tsx
 *   reentry-during-exit.test.tsx
 *
 * In Ember a child that's added back to `<AnimatePresence>` while its
 * previous incarnation is still exiting is a new element, so "re-entry"
 * tests check the new element and let the old one finish its exit.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { array, hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import Component from '@glimmer/component';
import { registerDestructor } from '@ember/destroyable';
import type Owner from '@ember/owner';
import { MotionGlobalConfig } from 'motion-utils';
import { motion, AnimatePresence } from 'ember-motion';
import { byTestId, container, nextFrame, until, wait } from './-utils.ts';

class Visible {
  @tracked isVisible = true;
}

const exit = { opacity: 0, transition: { duration: 10 } };

module(
  'ported | react | AnimatePresence inert exiting children',
  function (hooks) {
    setupRenderingTest(hooks);

    for (const mode of ['sync', 'wait', 'popLayout'] as const) {
      test(`sets inert on an exiting child in ${mode} mode, and not on a re-entering one`, async function (assert) {
        const s = new Visible();
        await render(
          <template>
            <AnimatePresence @mode={{mode}}>
              {{#if s.isVisible}}
                <motion.div data-testid="a" @exit={{exit}} />
              {{/if}}
            </AnimatePresence>
          </template>,
        );
        const element = byTestId('a')!;
        assert.false(element.hasAttribute('inert'));

        s.isVisible = false;
        await settled();
        assert.strictEqual(byTestId('a'), element);
        assert.true(element.hasAttribute('inert'));

        s.isVisible = true;
        await settled();
        const entering = [
          ...document.querySelectorAll('[data-testid="a"]'),
        ].find((el) => el !== element)!;
        assert.ok(entering, 'a new element enters');
        assert.false(entering.hasAttribute('inert'));
      });
    }

    test('sets inert on the outer element of a popLayout child', async function (assert) {
      const s = new Visible();
      await render(
        <template>
          <AnimatePresence @mode="popLayout">
            {{#if s.isVisible}}
              <div data-testid="outer"><motion.div
                  data-testid="inner"
                  @exit={{exit}}
                /></div>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      assert.true(byTestId('outer')!.hasAttribute('inert'));
    });

    test('keeps an inert attribute the child already had', async function (assert) {
      const s = new Visible();
      await render(
        <template>
          <AnimatePresence>
            {{#if s.isVisible}}
              <motion.div data-testid="a" inert @exit={{exit}} />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      assert.true(byTestId('a')!.hasAttribute('inert'));
      s.isVisible = true;
      await settled();
      for (const el of document.querySelectorAll('[data-testid="a"]')) {
        assert.true(el.hasAttribute('inert'));
      }
    });

    test('sets inert on exiting children of nested AnimatePresence', async function (assert) {
      class S {
        @tracked outer = true;
        @tracked inner = true;
      }
      const s = new S();
      await render(
        <template>
          <AnimatePresence>
            {{#if s.outer}}
              <motion.div data-testid="outer" @exit={{exit}}>
                <AnimatePresence>
                  {{#if s.inner}}
                    <motion.div data-testid="inner" @exit={{exit}} />
                  {{/if}}
                </AnimatePresence>
              </motion.div>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.inner = false;
      await settled();
      assert.true(byTestId('inner')!.hasAttribute('inert'));
      assert.false(byTestId('outer')!.hasAttribute('inert'));

      s.outer = false;
      await settled();
      assert.true(byTestId('outer')!.hasAttribute('inert'));
    });
  },
);

module(
  'ported | react | AnimatePresence child that mounts while exiting',
  function (hooks) {
    setupRenderingTest(hooks);

    test('exits when removed', async function (assert) {
      const cache: Record<string, { name: string; hasAction: boolean }> = {
        A: { name: 'A', hasAction: true },
        B: { name: 'B', hasAction: false },
      };
      class S {
        @tracked id = 'A';
        get item() {
          return cache[this.id]!;
        }
      }
      const s = new S();
      const starts: Record<string, unknown>[] = [];
      const onAnimationStart = (definition: Record<string, unknown>) =>
        starts.push(definition);
      const action = () =>
        [...document.querySelectorAll('button')].find((b) =>
          b.textContent!.includes('Action for A'),
        ) ?? null;

      await render(
        <template>
          <div>
            <p>Item {{s.item.name}}</p>
            <AnimatePresence>
              {{#if s.item.hasAction}}
                <motion.button
                  @initial={{hash opacity=0}}
                  @animate={{hash opacity=1}}
                  @exit={{hash opacity=0}}
                  @transition={{hash duration=0.05}}
                  @onAnimationStart={{onAnimationStart}}
                >Action for {{s.item.name}}</motion.button>
              {{/if}}
            </AnimatePresence>
          </div>
        </template>,
      );
      await wait(100);

      s.id = 'B';
      await settled();
      assert.dom('p').hasText('Item B');

      await until(() => !action());
      assert.true(starts.some((d) => d.opacity === 0));
      assert.strictEqual(action(), null);
    });
  },
);

module(
  'ported | react | AnimatePresence onExitComplete timing',
  function (hooks) {
    setupRenderingTest(hooks);

    test('fires after exiting children unmount and run their cleanups', async function (assert) {
      const log: string[] = [];
      class Child extends Component {
        constructor(owner: Owner, args: object) {
          super(owner, args);
          registerDestructor(this, () => log.push('cleanup'));
        }
        <template>
          <motion.div
            id="child"
            @exit={{hash opacity=0}}
            @transition={{hash duration=0.05}}
          />
        </template>
      }
      const s = new Visible();
      const onExitComplete = () =>
        log.push(
          document.getElementById('child')
            ? 'exitComplete:mounted'
            : 'exitComplete:unmounted',
        );
      await render(
        <template>
          <AnimatePresence @onExitComplete={{onExitComplete}}>
            {{#if s.isVisible}}<Child />{{/if}}
          </AnimatePresence>
        </template>,
      );
      log.length = 0;

      s.isVisible = false;
      await settled();
      await until(() => log.length === 2);
      assert.deepEqual(log, ['cleanup', 'exitComplete:unmounted']);
    });

    test('fires once per exit cycle', async function (assert) {
      let calls = 0;
      const onExitComplete = () => calls++;
      const s = new Visible();
      await render(
        <template>
          <AnimatePresence @onExitComplete={{onExitComplete}}>
            {{#if s.isVisible}}
              <motion.div
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.05}}
              />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await until(() => calls === 1);

      s.isVisible = true;
      await settled();
      s.isVisible = false;
      await settled();
      await until(() => calls === 2);

      await wait(100);
      assert.strictEqual(calls, 2);
    });

    test('still fires when a propagating parent removes it in the same update', async function (assert) {
      let inner = 0;
      let outer = 0;
      const onInner = () => inner++;
      const onOuter = () => outer++;
      const s = new Visible();
      await render(
        <template>
          <div id="c">
            <AnimatePresence @onExitComplete={{onOuter}}>
              {{#if s.isVisible}}
                <motion.div @exit={{hash opacity=0}}>
                  <AnimatePresence
                    @propagate={{true}}
                    @onExitComplete={{onInner}}
                  >
                    <motion.div
                      @exit={{hash opacity=0}}
                      @transition={{hash duration=0.05}}
                    />
                  </AnimatePresence>
                </motion.div>
              {{/if}}
            </AnimatePresence>
          </div>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await until(() => outer > 0);
      assert.strictEqual(inner, 1);
      assert.strictEqual(container().childElementCount, 0);
    });

    test("mode=wait: fires before the entering child's animations start", async function (assert) {
      // React logs the entering child's effects; Ember renders the entering
      // child at once (hidden) and mounts its motion element once the exit
      // completes, so log that instead.
      const log: string[] = [];
      class Page extends Component<{ Args: { id: string } }> {
        constructor(owner: Owner, args: { id: string }) {
          super(owner, args);
          registerDestructor(this, () => log.push(`cleanup ${args.id}`));
        }
        // Exits also fire onAnimationStart: only log the enter.
        start = (definition: { opacity?: number }) => {
          if (definition.opacity === 1) log.push(`mount ${this.args.id}`);
        };
        <template>
          <motion.div
            @animate={{hash opacity=1}}
            @exit={{hash opacity=0}}
            @transition={{hash duration=0.05}}
            @onAnimationStart={{this.start}}
          />
        </template>
      }
      class S {
        @tracked id = 'a';
      }
      const s = new S();
      const onExitComplete = () => log.push('exitComplete');
      await render(
        <template>
          <AnimatePresence @mode="wait" @onExitComplete={{onExitComplete}}>
            {{#each (array s.id) key="@identity" as |id|}}<Page
                @id={{id}}
              />{{/each}}
          </AnimatePresence>
        </template>,
      );
      await until(() => log.includes('mount a'));
      log.length = 0;

      s.id = 'b';
      await settled();
      await until(() => log.includes('mount b'));
      assert.deepEqual(log.slice(0, 3), [
        'cleanup a',
        'exitComplete',
        'mount b',
      ]);
    });
  },
);

module(
  'ported | react | AnimatePresence popLayout when popping moves the container',
  function (hooks) {
    setupRenderingTest(hooks);

    // Real layout instead of mocked rects: #parent is bottom-anchored in a
    // 300px column, so it moves down when the popped item leaves its flow.
    async function pop(
      anchorY: 'top' | 'bottom' | undefined,
      anchored: boolean,
    ) {
      const s = new Visible();
      const outerStyle = anchored
        ? 'height: 300px; display: flex; flex-direction: column; justify-content: flex-end'
        : 'height: 300px';
      await render(
        <template>
          <div style={{outerStyle}}>
            <div id="parent" style="position: relative">
              <AnimatePresence @mode="popLayout" @anchorY={{anchorY}}>
                {{#if s.isVisible}}
                  <motion.div
                    data-testid="item"
                    @style={{hash width="50px" height="50px"}}
                    @exit={{hash opacity=0}}
                    @transition={{hash duration=0.5}}
                  />
                {{/if}}
                <div style="height: 50px"></div>
              </AnimatePresence>
            </div>
          </div>
        </template>,
      );
      await nextFrame();
      const item = byTestId('item')!;
      const before = item.getBoundingClientRect();
      const parentBefore = document
        .getElementById('parent')!
        .getBoundingClientRect();

      s.isVisible = false;
      await settled();

      const parentAfter = document
        .getElementById('parent')!
        .getBoundingClientRect();
      // #ember-testing is scaled, so convert screen pixels to CSS pixels.
      const scale =
        parentBefore.width / document.getElementById('parent')!.offsetWidth;
      return {
        item,
        before: before.top / scale,
        after: item.getBoundingClientRect().top / scale,
        moved: (parentAfter.top - parentBefore.top) / scale,
      };
    }

    test('offsets the popped element back to where it was', async function (assert) {
      const { item, before, after, moved } = await pop(undefined, true);
      assert.strictEqual(moved, 50, 'the container moved');
      assert.strictEqual(getComputedStyle(item).position, 'absolute');
      assert.true(Math.abs(after - before) < 0.5, `${after} ~ ${before}`);
      assert.strictEqual(item.style.top, '-50px');
    });

    test('offsets a bottom-anchored popped element back to where it was', async function (assert) {
      const { item, before, after } = await pop('bottom', true);
      assert.true(Math.abs(after - before) < 0.5, `${after} ~ ${before}`);
      assert.strictEqual(item.style.top, '');
      // parent height (50) - height (50) - offsetTop (0) + 50
      assert.strictEqual(item.style.bottom, '50px');
    });

    test("leaves the popped element in place if the container didn't move", async function (assert) {
      const { item, before, after, moved } = await pop(undefined, false);
      assert.strictEqual(moved, 0);
      assert.true(Math.abs(after - before) < 0.5, `${after} ~ ${before}`);
      assert.strictEqual(item.style.top, '0px');
    });
  },
);

module(
  'ported | react | AnimatePresence re-entry during exit',
  function (hooks) {
    setupRenderingTest(hooks);

    hooks.beforeEach(() => {
      MotionGlobalConfig.instantAnimations = true;
    });
    hooks.afterEach(() => {
      MotionGlobalConfig.instantAnimations = false;
    });

    test("first child of initial={false} doesn't get stuck at initial after switching back", async function (assert) {
      class S {
        @tracked mode = 'bar';
      }
      const s = new S();
      await render(
        <template>
          <AnimatePresence @mode="popLayout" @initial={{false}}>
            {{#each (array s.mode) key="@identity" as |mode|}}
              <motion.div
                data-testid={{mode}}
                @initial={{hash opacity=0 scale=0}}
                @animate={{hash opacity=1 scale=1}}
                @exit={{hash opacity=0 scale=0}}
              />
            {{/each}}
          </AnimatePresence>
        </template>,
      );
      const bar = () => byTestId('bar')!;

      for (let i = 0; i < 2; i++) {
        s.mode = 'panel';
        await settled();
        s.mode = 'bar';
        await settled();
        await nextFrame();
        await nextFrame();
        await until(
          () => document.querySelectorAll('[data-testid]').length === 1,
        );
        assert.strictEqual(bar().style.opacity, '1');
      }
      assert.true(
        bar().style.transform === 'none' || bar().style.transform === '',
      );
    });

    test('first child of initial={false} replays its enter when re-entering after its exit completed', async function (assert) {
      MotionGlobalConfig.instantAnimations = false;
      const s = new Visible();
      const fastExit = { opacity: 0, transition: { duration: 0.05 } };
      const slowExit = { opacity: 0, transition: { duration: 10 } };
      await render(
        <template>
          <AnimatePresence @initial={{false}}>
            {{#if s.isVisible}}
              <div>
                <motion.div
                  data-testid="fast"
                  @initial={{hash opacity=0}}
                  @animate={{hash opacity=1}}
                  @exit={{fastExit}}
                  @transition={{hash duration=0.05}}
                />
                <motion.div @animate={{hash opacity=1}} @exit={{slowExit}} />
              </div>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      const fast = () => [
        ...document.querySelectorAll<HTMLElement>('[data-testid="fast"]'),
      ];
      assert.strictEqual(fast()[0]!.style.opacity, '1');

      s.isVisible = false;
      await settled();
      await wait(200);
      assert.strictEqual(fast()[0]!.style.opacity, '0');

      s.isVisible = true;
      await settled();
      await wait(200);
      // The re-entering group is new; the old one is still exiting.
      assert.strictEqual(fast().length, 2);
      assert.strictEqual(fast()[1]!.style.opacity, '1');
    });
  },
);

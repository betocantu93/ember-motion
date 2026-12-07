/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/components/AnimatePresence/__tests__/AnimatePresence.test.tsx
 *
 * React tracks AnimatePresence's children by `key`. In Ember the top-level
 * nodes of the `<AnimatePresence>` block are the children: `{{#if}}` and
 * `{{#each}}` replace React's conditional and keyed children. A keyed swap
 * (`<motion.div key={i}>`) becomes `{{#each (array this.i) key="@identity"}}`.
 * Manual frame stepping becomes real time with short transitions.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { array, hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import type { TOC } from '@ember/component/template-only';
import { motionValue, type Variants } from 'motion';
import {
  motion,
  AnimatePresence,
  LayoutGroup,
  createRef,
  useAnimation,
} from 'ember-motion';
import { byTestId, container, nextFrame, until, wait } from './-utils.ts';

class Visible {
  @tracked isVisible = true;
}
class Index {
  @tracked i = 0;
}

module('ported | react | AnimatePresence', function (hooks) {
  setupRenderingTest(hooks);

  test('Allows initial animation if no `initial` prop defined', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <AnimatePresence>
          <motion.div
            @animate={{hash x=100}}
            @style={{hash x=x}}
            @exit={{hash x=0}}
          />
        </AnimatePresence>
      </template>,
    );
    await until(() => x.get() !== 0);
    assert.notStrictEqual(x.get(), 0);
    assert.notStrictEqual(x.get(), 100);
  });

  test('Suppresses initial animation if `initial={false}`', async function (assert) {
    await render(
      <template>
        <div id="c">
          <AnimatePresence @initial={{false}}>
            <motion.div
              @initial={{hash x=0}}
              @animate={{hash x=100}}
              @exit={{hash opacity=0}}
            />
          </AnimatePresence>
        </div>
      </template>,
    );
    await wait(50);
    assert.strictEqual(
      (container().firstElementChild as HTMLElement).style.transform,
      'translateX(100px)',
    );
  });

  test('Normal rerenders work as expected', async function (assert) {
    class S {
      @tracked color = 'red';
    }
    const s = new S();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            <div style="background-color: {{s.color}}"></div>
          </AnimatePresence>
        </div>
      </template>,
    );
    s.color = 'green';
    await settled();
    assert.strictEqual(
      (container().firstElementChild as HTMLElement).style.backgroundColor,
      'green',
    );
  });

  test('Animates out a component when its removed', async function (assert) {
    const opacity = motionValue(1);
    const s = new Visible();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#if s.isVisible}}
              <motion.div
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
                @style={{hash opacity=opacity}}
              />
            {{/if}}
          </AnimatePresence>
        </div>
      </template>,
    );

    s.isVisible = false;
    await settled();

    // Check it's animating out
    await until(() => opacity.get() !== 1);
    assert.notStrictEqual(opacity.get(), 1);
    assert.notStrictEqual(opacity.get(), 0);
    assert.ok(container().firstElementChild, 'still rendered while exiting');

    // Check it's removed once the animation has completed
    await until(() => !container().firstElementChild);
    assert.strictEqual(opacity.get(), 0);
  });

  test('Allows nested exit animations', async function (assert) {
    const opacity = motionValue(0);
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence>
          {{#if s.isVisible}}
            <motion.div @exit={{hash x=100}}>
              <motion.div
                @animate={{hash opacity=0.9}}
                @style={{hash opacity=opacity}}
                @exit={{hash opacity=0.1}}
                @transition={{hash type=false}}
              />
            </motion.div>
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.9);

    s.isVisible = false;
    await settled();
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.1);
  });

  test('when: afterChildren fires correctly', async function (assert) {
    const parentOpacityOutput: unknown[] = [];
    const variants = { visible: { opacity: 1 }, hidden: { opacity: 0 } };
    let resolve: (n: number) => void;
    const done = new Promise<number>((r) => (resolve = r));
    const s = new Visible();
    const onUpdate = (v: unknown) => parentOpacityOutput.push(v);
    const onAnimationComplete = () => {
      if (!s.isVisible) resolve(parentOpacityOutput.length);
    };

    await render(
      <template>
        <AnimatePresence>
          {{#if s.isVisible}}
            <motion.div
              @initial={{false}}
              @animate="visible"
              @exit="hidden"
              @transition={{hash duration=0.2 when="afterChildren"}}
              @variants={{variants}}
              @onUpdate={{onUpdate}}
              @onAnimationComplete={{onAnimationComplete}}
            >
              <motion.div
                @variants={{variants}}
                @transition={{hash type=false}}
              />
            </motion.div>
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await nextFrame();
    await nextFrame();
    s.isVisible = false;
    await settled();

    assert.true((await done) > 1);
  });

  test("Animates a component back in if it's re-added before animating out", async function (assert) {
    const s = new Visible();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#if s.isVisible}}
              <motion.div
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
              />
            {{/if}}
          </AnimatePresence>
        </div>
      </template>,
    );
    await wait(50);
    s.isVisible = false;
    await settled();
    await wait(50);

    // In Ember the re-added child is a new element; the old one finishes
    // its exit alongside it.
    s.isVisible = true;
    await settled();

    await until(() => container().childElementCount === 1);
    await wait(150);
    const element = container().firstElementChild as HTMLElement;
    assert.strictEqual(element.style.opacity, '1');
    assert.false(element.hasAttribute('data-motion-exiting'));
  });

  test('Animates a component out after having an animation cancelled', async function (assert) {
    const s = new Visible();
    // Each re-entry renders a new element in Ember, so rather than sharing
    // one motion value between them, read the opacity each one renders.
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#if s.isVisible}}
              <motion.div
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
                @style={{hash opacity=1}}
              />
            {{/if}}
          </AnimatePresence>
        </div>
      </template>,
    );

    s.isVisible = false;
    await settled();
    s.isVisible = true;
    await settled();
    s.isVisible = false;
    await settled();

    // Check it's animating out
    const last = container().lastElementChild as HTMLElement;
    await until(() => {
      const opacity = parseFloat(getComputedStyle(last).opacity);
      return opacity > 0 && opacity < 1;
    });
    assert.ok(last.isConnected);

    // Check it's removed once the animation is expected to have completed
    await until(() => container().childElementCount === 0);
    assert.strictEqual(container().childElementCount, 0);
  });

  test('Removes a child with no animations', async function (assert) {
    const s = new Visible();
    await render(
      <template>
        <div id="c"><AnimatePresence>{{#if s.isVisible}}<div
              ></div>{{/if}}</AnimatePresence></div>
      </template>,
    );
    s.isVisible = false;
    await settled();
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Can cycle through multiple components', async function (assert) {
    const s = new Index();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#each (array s.i) key="@identity" as |i|}}
              <motion.div
                data-i={{i}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=1}}
              />
            {{/each}}
          </AnimatePresence>
        </div>
      </template>,
    );
    await wait(50);
    s.i = 1;
    await settled();
    await wait(300);
    s.i = 2;
    await settled();
    assert.strictEqual(container().childElementCount, 3);
  });

  test("Only renders one child at a time if mode === 'wait'", async function (assert) {
    const s = new Index();
    await render(
      <template>
        <div id="c">
          <AnimatePresence @mode="wait">
            {{#each (array s.i) key="@identity" as |i|}}
              <motion.div
                data-i={{i}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
              />
            {{/each}}
          </AnimatePresence>
        </div>
      </template>,
    );
    await wait(50);
    s.i = 1;
    await settled();
    await until(() => container().childElementCount === 1);
    await wait(50);
    s.i = 2;
    await settled();

    // Ember renders the entering child straight away; mode="wait" keeps it
    // hidden (display: none) until the exit completes.
    const shown = [...container().children].filter(
      (el) => getComputedStyle(el).display !== 'none',
    );
    assert.strictEqual(shown.length, 1);
    assert.strictEqual(shown[0]!.getAttribute('data-i'), '1');
  });

  test('Immediately remove child if no exit animations defined', async function (assert) {
    const s = new Index();
    await render(
      <template>
        <AnimatePresence @mode="wait">
          {{#each (array s.i) key="@identity" as |i|}}
            <motion.div
              data-testid={{i}}
              @animate={{hash opacity=1}}
              @transition={{hash duration=0.5}}
            />
          {{/each}}
        </AnimatePresence>
      </template>,
    );
    await wait(50);
    s.i = 1;
    await settled();
    await wait(100);
    s.i = 2;
    await settled();
    assert.ok(byTestId(2));
    assert.notOk(byTestId(1));
  });

  test('Fast animations with wait render the child content correctly', async function (assert) {
    const s = new Index();
    await render(
      <template>
        <AnimatePresence @mode="wait">
          {{#each (array s.i) key="@identity" as |i|}}
            <motion.div
              @initial={{false}}
              data-testid={{i}}
              @exit={{hash opacity=0}}
              @animate={{hash opacity=1}}
              @transition={{hash duration=0.1}}
            >{{i}}</motion.div>
          {{/each}}
        </AnimatePresence>
      </template>,
    );
    await wait(50);
    s.i = 1;
    await settled();
    await wait(50);
    s.i = 2;
    await settled();

    await until(() => byTestId(2) && !byTestId(0) && !byTestId(1));
    await wait(50);
    assert.strictEqual(byTestId(2)!.textContent, '2');
    assert.notStrictEqual(getComputedStyle(byTestId(2)!).display, 'none');
  });

  test('Fast animations with wait render the child content correctly (no initial={false})', async function (assert) {
    const s = new Index();
    await render(
      <template>
        <AnimatePresence @mode="wait">
          {{#each (array s.i) key="@identity" as |i|}}
            <motion.div
              data-testid={{i}}
              @exit={{hash opacity=0}}
              @animate={{hash opacity=1}}
              @transition={{hash duration=0.1}}
            >{{i}}</motion.div>
          {{/each}}
        </AnimatePresence>
      </template>,
    );
    await wait(50);
    s.i = 1;
    await settled();
    await wait(150);
    s.i = 2;
    await settled();

    await until(() => byTestId(2) && !byTestId(1));
    await until(() => byTestId(2)!.style.opacity === '1');
    assert.strictEqual(byTestId(2)!.textContent, '2');
  });

  test('Elements exit in sequence during fast renders', async function (assert) {
    class S {
      @tracked nums = [0, 1, 2, 3];
    }
    const s = new S();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#each s.nums key="@identity" as |i|}}
              <motion.div
                data-testid={{i}}
                @exit={{hash opacity=0}}
                @animate={{hash opacity=1}}
                @transition={{hash duration=0.01}}
              >{{i}}</motion.div>
            {{/each}}
          </AnimatePresence>
        </div>
      </template>,
    );
    const getTextContents = () =>
      [...container().querySelectorAll('[data-testid]')].map((el) =>
        parseInt(el.textContent!),
      );

    await wait(100);
    s.nums = [1, 2, 3];
    await settled();
    await until(() => getTextContents().length === 3);
    assert.deepEqual(getTextContents(), [1, 2, 3]);

    await wait(50);
    s.nums = [2, 3];
    await settled();
    await until(() => getTextContents().length === 2);
    assert.deepEqual(getTextContents(), [2, 3]);

    await wait(50);
    s.nums = [3];
    await settled();
    await until(() => getTextContents().length === 1);
    assert.deepEqual(getTextContents(), [3]);
  });

  test('Exit variants are triggered with `AnimatePresence.custom`, not that of the element.', async function (assert) {
    const variants: Variants = {
      enter: { x: 0, transition: { type: false } },
      exit: (i: number) => ({ x: i * 100, transition: { type: false } }),
    };
    const x = motionValue(0);
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence @custom={{2}}>
          {{#if s.isVisible}}
            <motion.div
              @custom={{1}}
              @variants={{variants}}
              @initial="exit"
              @animate="enter"
              @exit="exit"
              @style={{hash x=x}}
            />
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    s.isVisible = false;
    await settled();
    await nextFrame();
    assert.strictEqual(x.get(), 200);
  });

  test('Exit propagates through variants', async function (assert) {
    const variants: Variants = {
      enter: { opacity: 1, transition: { type: false } },
      exit: { opacity: 0, transition: { type: false } },
    };
    const opacity = motionValue(1);
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence>
          {{#if s.isVisible}}
            <motion.div
              @initial="enter"
              @animate="enter"
              @exit="exit"
              @variants={{variants}}
            >
              <motion.div @variants={{variants}}>
                <motion.div
                  @variants={{variants}}
                  @style={{hash opacity=opacity}}
                />
              </motion.div>
            </motion.div>
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    s.isVisible = false;
    await settled();
    await nextFrame();
    assert.strictEqual(opacity.get(), 0);
  });

  test('Handles external refs on a single child', async function (assert) {
    const ref = createRef<HTMLDivElement>();
    const s = new Index();
    await render(
      <template>
        <AnimatePresence @initial={{false}}>
          {{#each (array s.i) key="@identity" as |id|}}
            <motion.div
              data-id={{id}}
              @initial={{hash opacity=0}}
              @animate={{hash opacity=1}}
              @exit={{hash opacity=0}}
              {{ref}}
            />
          {{/each}}
        </AnimatePresence>
      </template>,
    );
    await wait(30);
    s.i = 1;
    await settled();
    s.i = 2;
    await settled();
    assert.strictEqual(ref.current!.getAttribute('data-id'), '2');
  });

  test("popLayout mode with anchorY='bottom' preserves bottom positioning", async function (assert) {
    const ref = createRef<HTMLDivElement>();
    const s = new Visible();
    await render(
      <template>
        <div style="position: relative; height: 200px; width: 200px">
          <AnimatePresence @mode="popLayout" @anchorY="bottom">
            {{#if s.isVisible}}
              <motion.div
                {{ref}}
                @style={{hash
                  position="absolute"
                  bottom=0
                  width="50px"
                  height="50px"
                }}
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.5}}
              />
            {{/if}}
          </AnimatePresence>
        </div>
      </template>,
    );
    await nextFrame();
    const element = ref.current!;
    const initialBottom =
      element.parentElement!.offsetHeight -
      element.offsetTop -
      element.offsetHeight;

    s.isVisible = false;
    await settled();
    await nextFrame();

    assert.strictEqual(getComputedStyle(element).position, 'absolute');
    assert.ok(element.isConnected, 'still exiting');
    const bottom =
      element.parentElement!.offsetHeight -
      element.offsetTop -
      element.offsetHeight;
    assert.true(initialBottom <= 1);
    assert.true(Math.abs(bottom - initialBottom) <= 1);
  });

  test("Switching mode from wait to popLayout doesn't break animations", async function (assert) {
    const opacity = motionValue(0);
    class S {
      @tracked mode: 'wait' | 'popLayout' = 'wait';
    }
    const s = new S();
    await render(
      <template>
        <AnimatePresence @mode={{s.mode}}>
          <motion.div
            @animate={{hash opacity=1}}
            @transition={{hash type=false}}
            @style={{hash opacity=opacity}}
          />
        </AnimatePresence>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
    s.mode = 'popLayout';
    await settled();
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test("Switching mode from popLayout to wait doesn't break animations", async function (assert) {
    const opacity = motionValue(0);
    class S {
      @tracked mode: 'wait' | 'popLayout' = 'popLayout';
    }
    const s = new S();
    await render(
      <template>
        <AnimatePresence @mode={{s.mode}}>
          <motion.div
            @animate={{hash opacity=1}}
            @transition={{hash type=false}}
            @style={{hash opacity=opacity}}
          />
        </AnimatePresence>
      </template>,
    );
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
    s.mode = 'wait';
    await settled();
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test("Exiting children don't reorder present children (#3746)", async function (assert) {
    class S {
      @tracked ids = ['a', 'persist', 'b'];
    }
    const s = new S();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>
            {{#each s.ids key="@identity" as |id|}}
              <motion.div
                data-id={{id}}
                @initial={{hash opacity=0}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=10}}
              />
            {{/each}}
          </AnimatePresence>
        </div>
      </template>,
    );
    await nextFrame();
    const persist = container().querySelector('[data-id="persist"]');

    // "a" and "b" exit, "c" and "d" enter, "persist" stays.
    s.ids = ['c', 'd', 'persist'];
    await settled();
    await nextFrame();

    const order = [...container().querySelectorAll('[data-id]')].map((el) =>
      el.getAttribute('data-id'),
    );
    assert.strictEqual(order.indexOf('a'), 0, order.join());
    assert.true(order.indexOf('b') > order.indexOf('persist'), order.join());
    assert.strictEqual(
      container().querySelector('[data-id="persist"]'),
      persist,
    );
  });
});

/* ---------------------------------------------------------------------- */
/* AnimatePresence with custom components                                 */
/* ---------------------------------------------------------------------- */

const exitVariants: Variants = {
  enter: { x: 0, transition: { type: false } },
  exit: (i: number) => ({ x: i * 100, transition: { type: false } }),
};

const CustomComponent: TOC<{
  Args: { x: unknown; initial?: string; animate?: string; exit?: string };
  Blocks: { default: [] };
}> = <template>
  <motion.div
    @custom={{1}}
    @variants={{exitVariants}}
    @style={{hash x=@x}}
    @initial={{@initial}}
    @animate={{@animate}}
    @exit={{@exit}}
  >{{yield}}</motion.div>
</template>;

module(
  'ported | react | AnimatePresence with custom components',
  function (hooks) {
    setupRenderingTest(hooks);

    test('Does nothing on initial render by default', async function (assert) {
      const x = motionValue(0);
      const Custom = <template>
        <motion.div
          @animate={{hash x=100}}
          @style={{hash x=x}}
          @exit={{hash x=0}}
        />
      </template>;
      await render(
        <template>
          <AnimatePresence><Custom /></AnimatePresence>
        </template>,
      );
      await until(() => x.get() !== 0);
      assert.notStrictEqual(x.get(), 100);
    });

    test('Suppresses initial animation if `initial={false}`', async function (assert) {
      const Custom = <template>
        <motion.div
          @initial={{hash x=0}}
          @animate={{hash x=100}}
          @exit={{hash x=0}}
        />
      </template>;
      await render(
        <template>
          <div id="c"><AnimatePresence @initial={{false}}><Custom
              /></AnimatePresence></div>
        </template>,
      );
      await wait(50);
      assert.strictEqual(
        (container().firstElementChild as HTMLElement).style.transform,
        'translateX(100px)',
      );
    });

    test("Animation controls children of initial={false} don't throw", async function (assert) {
      const controls = useAnimation(this.owner);
      await render(
        <template>
          <AnimatePresence @initial={{false}}>
            <motion.div @animate={{controls}} />
          </AnimatePresence>
        </template>,
      );
      assert.ok(true);
    });

    test('Animates out a component when its removed', async function (assert) {
      const opacity = motionValue(1);
      const s = new Visible();
      const Custom = <template>
        <motion.div
          @exit={{hash opacity=0}}
          @transition={{hash duration=0.1}}
          @style={{hash opacity=opacity}}
        />
      </template>;
      await render(
        <template>
          <div id="c"><AnimatePresence>{{#if s.isVisible}}<Custom
                />{{/if}}</AnimatePresence></div>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await until(() => opacity.get() !== 1);
      assert.notStrictEqual(opacity.get(), 0);
      await until(() => !container().firstElementChild);
      assert.strictEqual(container().firstElementChild, null);
    });

    test('Can cycle through multiple components', async function (assert) {
      const s = new Index();
      const Custom = <template>
        <motion.div
          @animate={{hash opacity=1}}
          @exit={{hash opacity=0}}
          @transition={{hash duration=1}}
        />
      </template>;
      await render(
        <template>
          <div id="c">
            <AnimatePresence>
              {{#each (array s.i) key="@identity"}}<Custom />{{/each}}
            </AnimatePresence>
          </div>
        </template>,
      );
      await wait(50);
      s.i = 1;
      await settled();
      await wait(150);
      s.i = 2;
      await settled();
      assert.strictEqual(container().childElementCount, 3);
    });

    test('Exit variants are triggered with `AnimatePresence.custom`, not that of the element.', async function (assert) {
      const x = motionValue(0);
      const s = new Visible();
      await render(
        <template>
          <AnimatePresence @custom={{2}}>
            {{#if s.isVisible}}
              <CustomComponent
                @x={{x}}
                @initial="exit"
                @animate="enter"
                @exit="exit"
              />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await nextFrame();
      assert.strictEqual(x.get(), 200);
    });

    test('Exit variants are triggered with `AnimatePresence.custom` throughout the tree', async function (assert) {
      const xParent = motionValue(0);
      const xChild = motionValue(0);
      const s = new Visible();
      await render(
        <template>
          <AnimatePresence @custom={{2}}>
            {{#if s.isVisible}}
              <CustomComponent
                @x={{xParent}}
                @initial="exit"
                @animate="enter"
                @exit="exit"
              >
                <CustomComponent @x={{xChild}} />
              </CustomComponent>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      await nextFrame();
      s.isVisible = false;
      await settled();
      await nextFrame();
      assert.deepEqual([xParent.get(), xChild.get()], [200, 200]);
    });

    test('Sibling AnimatePresence wrapped in LayoutGroup remove exiting elements', async function (assert) {
      const opacityA = motionValue(1);
      const opacityB = motionValue(1);
      const s = new Visible();
      await render(
        <template>
          <LayoutGroup>
            <AnimatePresence>
              {{#if s.isVisible}}
                <motion.div
                  data-testid="a"
                  @exit={{hash opacity=0}}
                  @transition={{hash type=false}}
                  @style={{hash opacity=opacityA}}
                />
              {{/if}}
            </AnimatePresence>
            <AnimatePresence>
              {{#if s.isVisible}}
                <motion.div
                  data-testid="b"
                  @exit={{hash opacity=0}}
                  @transition={{hash type=false}}
                  @style={{hash opacity=opacityB}}
                />
              {{/if}}
            </AnimatePresence>
          </LayoutGroup>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await nextFrame();
      await wait(50);
      assert.strictEqual(opacityA.get(), 0);
      assert.strictEqual(opacityB.get(), 0);
      assert.strictEqual(byTestId('a'), null);
      assert.strictEqual(byTestId('b'), null);
    });

    test('nested AnimatePresence should not animate exit', async function (assert) {
      const outerOpacity = motionValue(1);
      const innerOpacity = motionValue(1);
      const s = new Visible();
      let resolve: () => void;
      const completed = new Promise<void>((r) => (resolve = r));
      const complete = () => resolve();
      await render(
        <template>
          <AnimatePresence @onExitComplete={{complete}}>
            {{#if s.isVisible}}
              <motion.div
                data-testid="outer"
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
                @style={{hash opacity=outerOpacity}}
              >
                <AnimatePresence>
                  <motion.div
                    data-testid="inner"
                    @exit={{hash opacity=0}}
                    @transition={{hash duration=0.1}}
                    @style={{hash opacity=innerOpacity}}
                  />
                </AnimatePresence>
              </motion.div>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await completed;
      await nextFrame();
      await nextFrame();
      assert.strictEqual(outerOpacity.get(), 0);
      assert.strictEqual(innerOpacity.get(), 1);
      assert.strictEqual(byTestId('outer'), null);
      assert.strictEqual(byTestId('inner'), null);
    });

    test('nested AnimatePresence should animate exit when propagate is true', async function (assert) {
      const outerOpacity = motionValue(1);
      const innerOpacity = motionValue(1);
      const s = new Visible();
      let resolve: () => void;
      const completed = new Promise<void>((r) => (resolve = r));
      const complete = () => resolve();
      await render(
        <template>
          <AnimatePresence @onExitComplete={{complete}}>
            {{#if s.isVisible}}
              <motion.div
                data-testid="outer"
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
                @style={{hash opacity=outerOpacity}}
              >
                <AnimatePresence @propagate={{true}}>
                  <motion.div
                    data-testid="inner"
                    @exit={{hash opacity=0}}
                    @transition={{hash duration=0.1}}
                    @style={{hash opacity=innerOpacity}}
                  />
                </AnimatePresence>
              </motion.div>
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      s.isVisible = false;
      await settled();
      await completed;
      await nextFrame();
      await nextFrame();
      assert.strictEqual(outerOpacity.get(), 0);
      assert.strictEqual(innerOpacity.get(), 0);
      assert.strictEqual(byTestId('outer'), null);
      assert.strictEqual(byTestId('inner'), null);
    });

    const switchVariants: Variants = {
      enter: (custom: string) => ({
        ...(custom === 'fade' ? { opacity: 0 } : { x: -100 }),
        transition: { duration: 0.1 },
      }),
      center: { opacity: 1, x: 0, transition: { duration: 0.1 } },
      exit: (custom: string) => ({
        ...(custom === 'fade' ? { opacity: 0 } : { x: 100 }),
        transition: { duration: 0.1 },
      }),
    };
    const items = [
      { id: 'a', transition: 'fade' },
      { id: 'b', transition: 'slide' },
      { id: 'c', transition: 'fade' },
      { id: 'd', transition: 'slide' },
    ];
    class Active {
      @tracked active = 0;
      get item() {
        return items[this.active]!;
      }
      get list() {
        return [this.item];
      }
    }

    test('Removes exiting children during rapid key switches with dynamic custom variants', async function (assert) {
      const s = new Active();
      await render(
        <template>
          <div id="c">
            <AnimatePresence @custom={{s.item.transition}}>
              {{#each s.list key="id" as |item|}}
                <motion.div
                  data-testid={{item.id}}
                  @variants={{switchVariants}}
                  @initial="enter"
                  @animate="center"
                  @exit="exit"
                  @custom={{item.transition}}
                />
              {{/each}}
            </AnimatePresence>
          </div>
        </template>,
      );
      for (const i of [1, 2, 3]) {
        s.active = i;
        await settled();
      }
      await until(() => container().childElementCount === 1);
      await wait(100);
      assert.strictEqual(container().childElementCount, 1);
      assert.ok(byTestId('d'));
    });

    test('Fires onExitComplete during rapid key switches with dynamic custom variants', async function (assert) {
      const s = new Active();
      let exitCompleteCount = 0;
      const onExitComplete = () => exitCompleteCount++;
      await render(
        <template>
          <AnimatePresence
            @custom={{s.item.transition}}
            @onExitComplete={{onExitComplete}}
          >
            {{#each s.list key="id" as |item|}}
              <motion.div
                @variants={{switchVariants}}
                @initial="enter"
                @animate="center"
                @exit="exit"
                @custom={{item.transition}}
              />
            {{/each}}
          </AnimatePresence>
        </template>,
      );
      for (const i of [1, 2, 3]) {
        s.active = i;
        await settled();
      }
      await until(() => exitCompleteCount > 0);
      assert.true(exitCompleteCount > 0);
    });

    test('Re-entering child replays enter animation when exit was complete', async function (assert) {
      const enterCustomValues: number[] = [];
      const variants: Variants = {
        enter: (direction: number) => {
          enterCustomValues.push(direction);
          return { x: direction > 0 ? 1000 : -1000, opacity: 0 };
        },
        center: { x: 0, opacity: 1 },
        exit: (direction: number) => ({
          x: direction < 0 ? 1000 : -1000,
          opacity: 0,
        }),
      };
      class S {
        @tracked showA = true;
        @tracked showB = true;
        @tracked direction = 0;
      }
      const s = new S();
      await render(
        <template>
          <AnimatePresence @initial={{false}} @custom={{s.direction}}>
            {{#if s.showA}}
              <motion.div
                @custom={{s.direction}}
                @variants={{variants}}
                @initial="enter"
                @animate="center"
                @exit="exit"
                @transition={{hash duration=10}}
              />
            {{/if}}
            {{#if s.showB}}
              <motion.div
                data-testid="b"
                @custom={{s.direction}}
                @variants={{variants}}
                @initial="enter"
                @animate="center"
                @exit="exit"
                @transition={{hash type=false}}
              />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      await nextFrame();

      // Remove both: a exits slowly (10s), b exits instantly.
      s.showA = false;
      s.showB = false;
      s.direction = -1;
      await settled();
      await nextFrame();

      enterCustomValues.length = 0;
      s.showB = true;
      s.direction = 1;
      await settled();
      await nextFrame();

      assert.true(enterCustomValues.includes(1));
    });

    test('Re-entering child with object-form initial resets to initial values when exit was complete', async function (assert) {
      const opacity = motionValue(1);
      const opacityChanges: number[] = [];
      opacity.on('change', (v) => opacityChanges.push(v));
      class S {
        @tracked showA = true;
        @tracked showB = true;
      }
      const s = new S();
      await render(
        <template>
          <AnimatePresence>
            {{#if s.showA}}
              <motion.div
                @initial={{hash x=0}}
                @animate={{hash x=100}}
                @exit={{hash x=-100}}
                @transition={{hash duration=10}}
              />
            {{/if}}
            {{#if s.showB}}
              <motion.div
                @initial={{hash opacity=0.5}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @style={{hash opacity=opacity}}
                @transition={{hash type=false}}
              />
            {{/if}}
          </AnimatePresence>
        </template>,
      );
      await nextFrame();

      s.showA = false;
      s.showB = false;
      await settled();
      await nextFrame();
      assert.strictEqual(opacity.get(), 0);

      opacityChanges.length = 0;
      s.showB = true;
      await settled();
      await nextFrame();

      assert.true(opacityChanges.length > 0);
      assert.strictEqual(opacityChanges[0], 0.5);
    });

    test("Does not get stuck when state changes cause rapid key alternation in mode='wait' (#3141)", async function (assert) {
      class S {
        @tracked key = 0;
        @tracked loading = true;
        get contentKey() {
          return this.loading ? `loading-${this.key}` : `document-${this.key}`;
        }
        get list() {
          return [this.contentKey];
        }
      }
      const s = new S();
      await render(
        <template>
          <AnimatePresence @mode="wait">
            {{#each s.list key="@identity" as |contentKey|}}
              <motion.div
                data-testid="content"
                @initial={{hash opacity=0}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
              >{{contentKey}}</motion.div>
            {{/each}}
          </AnimatePresence>
        </template>,
      );

      // Rapidly cycle through keys, each flipping loading -> loaded.
      for (let i = 0; i < 4; i++) {
        s.key++;
        s.loading = true;
        await settled();
        s.loading = false;
        await settled();
      }

      await until(
        () => document.querySelectorAll('[data-testid="content"]').length === 1,
      );
      await wait(50);
      const content = byTestId('content')!;
      assert.true(content.textContent!.includes('document-'));
      assert.false(content.textContent!.includes('loading-'));
      assert.notStrictEqual(getComputedStyle(content).display, 'none');
    });

    test("Shows latest child after rapid key switches in mode='wait'", async function (assert) {
      const s = new Index();
      await render(
        <template>
          <div id="c">
            <AnimatePresence @mode="wait">
              {{#each (array s.i) key="@identity" as |i|}}
                <motion.div
                  data-testid="content"
                  @initial={{hash opacity=0}}
                  @animate={{hash opacity=1}}
                  @exit={{hash opacity=0}}
                  @transition={{hash duration=0.1}}
                >{{i}}</motion.div>
              {{/each}}
            </AnimatePresence>
          </div>
        </template>,
      );
      for (const i of [1, 2, 3]) {
        s.i = i;
        await settled();
      }
      await until(() => container().childElementCount === 1);
      await wait(50);
      assert.strictEqual(container().childElementCount, 1);
      assert.strictEqual(byTestId('content')!.textContent, '3');
      assert.notStrictEqual(
        getComputedStyle(byTestId('content')!).display,
        'none',
      );
    });

    test('Removes child when nested variant children have exit matching current values (#3078)', async function (assert) {
      const s = new Visible();
      const listVariants = {
        hidden: {},
        visible: { transition: { staggerChildren: 0.05 } },
      };
      const itemVariants = {
        hidden: { opacity: 0, scale: 0.5 },
        visible: { opacity: 1, scale: 1 },
      };
      const itemExit = { opacity: 1, scale: 1, transition: { duration: 100 } };
      await render(
        <template>
          <div id="c">
            <AnimatePresence @mode="wait">
              {{#if s.isVisible}}
                <motion.div
                  @initial={{hash opacity=0}}
                  @animate={{hash opacity=1}}
                  @exit={{hash opacity=0}}
                  @transition={{hash type=false}}
                >
                  <motion.ul
                    @initial="hidden"
                    @animate="visible"
                    @variants={{listVariants}}
                  >
                    <motion.li
                      @variants={{itemVariants}}
                      @exit={{itemExit}}
                      @transition={{hash type=false}}
                    />
                    <motion.li
                      @variants={{itemVariants}}
                      @exit={{itemExit}}
                      @transition={{hash type=false}}
                    />
                  </motion.ul>
                </motion.div>
              {{/if}}
            </AnimatePresence>
          </div>
        </template>,
      );
      await wait(200);
      assert.strictEqual(container().childElementCount, 1);

      s.isVisible = false;
      await settled();
      await until(() => container().childElementCount === 0);
      assert.strictEqual(container().childElementCount, 0);
    });
  },
);

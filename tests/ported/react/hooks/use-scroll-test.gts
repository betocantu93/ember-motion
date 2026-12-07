// Ported from framer-motion/src/value/__tests__/use-scroll.test.tsx (MIT)
//
// The original mocks element measurements (clientHeight, scrollTop, …) in
// jsdom. Here the container and target are laid out for real, with explicit
// sizes and hidden scrollbars, and scrolled for real.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { htmlSafe } from '@ember/template';
import { supportsFlags } from 'motion-dom';
import {
  createRef,
  useScroll,
  useTransform,
  type ElementRef,
  type MotionValue,
} from 'ember-motion';

type ScrollValues = ReturnType<typeof useScroll>;
type Accelerate = MotionValue['accelerate'] & {
  times: number[];
  keyframes: unknown[];
  ease: unknown;
};

module('ported(react) hooks | useScroll accelerate', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(function () {
    supportsFlags.scrollTimeline = undefined;
    supportsFlags.viewTimeline = undefined;
  });

  const renderWith = async (options: (target: ElementRef) => object) => {
    let values!: ScrollValues;
    class Demo extends Component {
      target = createRef();
      values = (values = useScroll(this, options(this.target)));
      <template>
        <div {{this.target}}></div>
      </template>
    }
    await render(<template><Demo /></template>);
    return values;
  };

  test('sets accelerate on progress values when ScrollTimeline is supported and no target', async function (assert) {
    supportsFlags.scrollTimeline = true;
    const { scrollXProgress, scrollYProgress } = await renderWith(() => ({}));
    assert.ok(scrollXProgress.accelerate);
    assert.ok(scrollYProgress.accelerate);
  });

  test('sets accelerate when target ref is provided and ViewTimeline is supported', async function (assert) {
    supportsFlags.viewTimeline = true;
    const { scrollXProgress, scrollYProgress } = await renderWith((target) => ({
      target,
    }));
    assert.ok(scrollXProgress.accelerate);
    assert.ok(scrollYProgress.accelerate);
  });

  test('does not set accelerate when target ref is provided and ViewTimeline is not supported', async function (assert) {
    supportsFlags.scrollTimeline = true;
    supportsFlags.viewTimeline = false;
    const { scrollXProgress, scrollYProgress } = await renderWith((target) => ({
      target,
    }));
    assert.strictEqual(scrollXProgress.accelerate, undefined);
    assert.strictEqual(scrollYProgress.accelerate, undefined);
  });

  test('does not set accelerate when target offset has no ViewTimeline range', async function (assert) {
    supportsFlags.viewTimeline = true;
    const { scrollXProgress, scrollYProgress } = await renderWith((target) => ({
      target,
      offset: ['start center', 'end start'],
    }));
    assert.strictEqual(scrollXProgress.accelerate, undefined);
    assert.strictEqual(scrollYProgress.accelerate, undefined);
  });

  test('does not set accelerate when ScrollTimeline is not supported', async function (assert) {
    supportsFlags.scrollTimeline = false;
    const { scrollXProgress, scrollYProgress } = await renderWith(() => ({}));
    assert.strictEqual(scrollXProgress.accelerate, undefined);
    assert.strictEqual(scrollYProgress.accelerate, undefined);
  });

  test('propagates accelerate through useTransform', async function (assert) {
    supportsFlags.scrollTimeline = true;
    const { scrollYProgress } = await renderWith(() => ({}));
    const opacity = useTransform(scrollYProgress, [0, 1], [0, 1]);
    assert.ok(opacity.accelerate);
  });

  test("holds useTransform's end values across the whole accelerated timeline", async function (assert) {
    supportsFlags.scrollTimeline = true;
    const { scrollYProgress } = await renderWith(() => ({}));
    const opacity = useTransform(scrollYProgress, [0.25, 0.5], [0.2, 1], {
      ease: [(v: number) => v],
    });
    const accelerate = opacity.accelerate as Accelerate;

    // WAAPI fills missing 0 and 1 offsets with the underlying value
    assert.deepEqual(accelerate.times, [0, 0.25, 0.5, 1]);
    assert.deepEqual(accelerate.keyframes, [0.2, 0.2, 1, 1]);
    // An extra leading ease keeps each easing on its original segment
    assert.strictEqual((accelerate.ease as unknown[]).length, 2);
  });

  test("doesn't accelerate useTransform with a mixer, as WAAPI can't call it", async function (assert) {
    supportsFlags.scrollTimeline = true;
    const { scrollYProgress } = await renderWith(() => ({}));
    const filter = useTransform(
      scrollYProgress,
      [0, 1],
      ['blur(0px)', 'blur(10px)'],
      {
        mixer: () => () => 'blur(5px)',
      },
    );
    assert.strictEqual(filter.accelerate, undefined);
  });
});

module(
  'ported(react) hooks | useScroll scrollXLength/scrollYLength (#2189)',
  function (hooks) {
    setupRenderingTest(hooks);

    hooks.afterEach(function () {
      supportsFlags.scrollTimeline = undefined;
      supportsFlags.viewTimeline = undefined;
    });

    const containerStyle = (width: number, height: number) =>
      htmlSafe(
        `position: relative; overflow: scroll; scrollbar-width: none; width: ${width}px; height: ${height}px`,
      );

    test("exposes each axis's maximum scroll offset", async function (assert) {
      let values!: ScrollValues;
      class Demo extends Component {
        container = createRef<HTMLDivElement>();
        values = (values = useScroll(this, { container: this.container }));
        <template>
          <div style={{containerStyle 400 500}} {{this.container}}>
            <div style="width: 1000px; height: 3000px"></div>
          </div>
        </template>
      }
      await render(<template><Demo /></template>);
      const container = this.element.firstElementChild as HTMLElement;
      container.scrollLeft = 100;
      container.scrollTop = 500;

      await waitUntil(
        () => values.scrollY.get() === 500 && values.scrollX.get() === 100,
      );

      const {
        scrollX,
        scrollY,
        scrollYProgress,
        scrollXLength,
        scrollYLength,
      } = values;

      assert.strictEqual(scrollY.get(), 500);
      assert.strictEqual(scrollYProgress.get(), 0.2);
      assert.strictEqual(scrollYLength.get(), 2500);

      assert.strictEqual(scrollX.get(), 100);
      assert.strictEqual(scrollXLength.get(), 600);

      // Distance from the end, as asked for in #2189
      assert.strictEqual(scrollYLength.get() - scrollY.get(), 2000);
    });

    test("is the container's maximum scroll offset when tracking a target with an offset", async function (assert) {
      let values!: ScrollValues;
      class Demo extends Component {
        container = createRef<HTMLDivElement>();
        target = createRef<HTMLDivElement>();
        values = (values = useScroll(this, {
          container: this.container,
          target: this.target,
          offset: ['start end', 'end start'],
        }));
        <template>
          <div style={{containerStyle 400 500}} {{this.container}}>
            <div style="height: 3000px"></div>
            <div
              style="position: absolute; top: 1000px; left: 0; width: 400px; height: 200px"
              {{this.target}}
            ></div>
          </div>
        </template>
      }
      await render(<template><Demo /></template>);
      const container = this.element.firstElementChild as HTMLElement;
      container.scrollTop = 850;

      await waitUntil(() => values.scrollY.get() === 850);

      const { scrollY, scrollYProgress, scrollYLength } = values;

      // Progress follows the target: offsets resolve to 500 and 1200
      assert.strictEqual(scrollY.get(), 850);
      assert.strictEqual(scrollYProgress.get(), 0.5);
      assert.strictEqual(scrollYLength.get(), 2500);
    });

    test('updates when the container resizes', async function (assert) {
      let values!: ScrollValues;
      class Demo extends Component {
        container = createRef<HTMLDivElement>();
        values = (values = useScroll(this, { container: this.container }));
        <template>
          <div style={{containerStyle 400 500}} {{this.container}}>
            <div style="height: 3000px"></div>
          </div>
        </template>
      }
      await render(<template><Demo /></template>);
      const container = this.element.firstElementChild as HTMLElement;
      container.scrollTop = 500;

      await waitUntil(() => values.scrollY.get() === 500);
      assert.strictEqual(values.scrollYLength.get(), 2500);

      container.style.height = '1000px';
      window.dispatchEvent(new Event('resize'));
      await waitUntil(() => values.scrollYLength.get() === 2000);

      assert.strictEqual(values.scrollYLength.get(), 2000);
      assert.strictEqual(values.scrollYProgress.get(), 0.25);
    });

    test('is set alongside accelerated progress values', async function (assert) {
      supportsFlags.scrollTimeline = true;
      let values!: ScrollValues;
      class Demo extends Component {
        container = createRef<HTMLDivElement>();
        values = (values = useScroll(this, { container: this.container }));
        <template>
          <div style={{containerStyle 400 500}} {{this.container}}>
            <div style="height: 3000px"></div>
          </div>
        </template>
      }
      await render(<template><Demo /></template>);
      await waitUntil(() => values.scrollYLength.get() === 2500);

      assert.ok(values.scrollYProgress.accelerate);
      assert.strictEqual(values.scrollYLength.accelerate, undefined);
      assert.strictEqual(values.scrollYLength.get(), 2500);
    });
  },
);

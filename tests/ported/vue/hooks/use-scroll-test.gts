// Ported from motion-vue/packages/motion/src/value/__tests__/use-scroll.test.ts and
// value/__tests__/use-scroll.test.tsx (MIT)
//
// The Vue suite mocks `scroll()` to inspect the options it's given. Ember
// can't mock ES module exports, so these check the same behaviour by
// scrolling real, explicitly sized containers.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { htmlSafe } from '@ember/template';
import { supportsFlags, type AnimationPlaybackControls } from 'motion-dom';
import { createRef, useScroll, type MotionValue } from 'ember-motion';

type ScrollValues = ReturnType<typeof useScroll>;

const boxStyle = (width: number, height: number) =>
  htmlSafe(
    `position: relative; overflow: scroll; scrollbar-width: none; width: ${width}px; height: ${height}px`,
  );

const read = (value: MotionValue) => value.get();

const delay = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

module('ported(vue) hooks | useScroll', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(function () {
    supportsFlags.scrollTimeline = undefined;
    supportsFlags.viewTimeline = undefined;
  });

  test('reports each axis length as the distance left to scroll', async function (assert) {
    let values!: ScrollValues;
    class Demo extends Component {
      container = createRef<HTMLDivElement>();
      values = (values = useScroll(this, { container: this.container }));
      <template>
        <div style={{boxStyle 50 100}} {{this.container}}>
          <div style="width: 250px; height: 400px"></div>
        </div>
      </template>
    }
    await render(<template><Demo /></template>);
    const container = this.element.firstElementChild as HTMLElement;
    container.scrollTop = 40;
    container.scrollLeft = 10;

    await waitUntil(
      () =>
        values.scrollXLength.get() === 200 &&
        values.scrollYLength.get() === 300,
    );
    assert.deepEqual(
      { x: values.scrollXLength.get(), y: values.scrollYLength.get() },
      { x: 200, y: 300 },
    );
  });

  test('should return motion values starting at 0', async function (assert) {
    class Demo extends Component {
      values = useScroll(this);
      <template>
        <div
          data-scroll-x={{read this.values.scrollX}}
          data-scroll-y={{read this.values.scrollY}}
          data-scroll-x-progress={{read this.values.scrollXProgress}}
          data-scroll-y-progress={{read this.values.scrollYProgress}}
        ></div>
      </template>
    }
    await render(<template><Demo /></template>);
    const el = this.element.firstElementChild as HTMLElement;
    assert.strictEqual(el.dataset.scrollX, '0');
    assert.strictEqual(el.dataset.scrollY, '0');
    assert.strictEqual(el.dataset.scrollXProgress, '0');
    assert.strictEqual(el.dataset.scrollYProgress, '0');
  });

  test('should resolve container element ref and update from scroll', async function (assert) {
    let values!: ScrollValues;
    class Demo extends Component {
      container = createRef<HTMLDivElement>();
      values = (values = useScroll(this, { container: this.container }));
      <template>
        <div class="container" style={{boxStyle 100 100}} {{this.container}}>
          <div style="width: 500px; height: 300px"></div>
        </div>
      </template>
    }
    await render(<template><Demo /></template>);
    const container = this.element.querySelector('.container') as HTMLElement;
    container.scrollLeft = 100;
    container.scrollTop = 100;

    await waitUntil(
      () => values.scrollX.get() === 100 && values.scrollY.get() === 100,
    );
    assert.strictEqual(values.scrollX.get(), 100);
    assert.strictEqual(values.scrollXProgress.get(), 0.25);
    assert.strictEqual(values.scrollY.get(), 100);
    assert.strictEqual(values.scrollYProgress.get(), 0.5);
  });

  test('should resolve target element ref and pass the offset', async function (assert) {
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
        <div style={{boxStyle 100 100}} {{this.container}}>
          <div style="height: 1000px"></div>
          <div
            class="target"
            style="position: absolute; top: 200px; width: 10px; height: 100px"
            {{this.target}}
          ></div>
        </div>
      </template>
    }
    await render(<template><Demo /></template>);
    const container = this.element.firstElementChild as HTMLElement;
    // "start end" = 200 - 100 = 100, "end start" = 300: halfway at 200.
    container.scrollTop = 200;

    await waitUntil(() => values.scrollY.get() === 200);
    assert.strictEqual(values.scrollYProgress.get(), 0.5);
  });

  test('should pass trackContentSize through to scroll', async function (assert) {
    let values!: ScrollValues;
    class Size {
      @tracked height = 300;
    }
    const size = new Size();
    class Demo extends Component {
      container = createRef<HTMLDivElement>();
      values = (values = useScroll(this, {
        container: this.container,
        trackContentSize: true,
      }));
      get contentStyle() {
        return htmlSafe(`height: ${size.height}px`);
      }
      <template>
        <div style={{boxStyle 100 100}} {{this.container}}>
          <div style={{this.contentStyle}}></div>
        </div>
      </template>
    }
    await render(<template><Demo /></template>);
    await waitUntil(() => values.scrollYLength.get() === 200);

    // Content grows without the container or window resizing.
    size.height = 600;
    await settled();
    await waitUntil(() => values.scrollYLength.get() === 500, {
      timeout: 2000,
    });
    assert.strictEqual(values.scrollYLength.get(), 500);
  });

  test('should cleanup scroll listener on unmount', async function (assert) {
    let values!: ScrollValues;
    class Show {
      @tracked show = true;
    }
    const state = new Show();
    const container = document.createElement('div');
    container.style.cssText =
      'overflow: scroll; scrollbar-width: none; width: 100px; height: 100px';
    container.innerHTML = '<div style="height: 300px"></div>';
    this.element.appendChild(container);
    const ref = { current: container };

    class Demo extends Component {
      values = (values = useScroll(this, { container: ref }));
    }
    await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    this.element.appendChild(container);
    container.scrollTop = 50;
    await waitUntil(() => values.scrollY.get() === 50);

    state.show = false;
    await settled();
    container.scrollTop = 150;
    await delay(100);
    assert.strictEqual(values.scrollY.get(), 50);
  });

  test('should handle an undefined container gracefully', async function (assert) {
    let values!: ScrollValues;
    class Demo extends Component {
      values = (values = useScroll(this, { container: undefined }));
    }
    await render(<template><Demo /></template>);
    await delay(10);
    assert.strictEqual(typeof values.scrollY.get(), 'number');
  });

  module('scroll timeline acceleration', function () {
    test('sets accelerate on progress values when ScrollTimeline is supported (no target)', async function (assert) {
      supportsFlags.scrollTimeline = true;
      let values!: ScrollValues;
      class Demo extends Component {
        values = (values = useScroll(this));
      }
      await render(<template><Demo /></template>);

      assert.ok(values.scrollXProgress.accelerate);
      assert.ok(values.scrollYProgress.accelerate);
      assert.strictEqual(values.scrollX.accelerate, undefined);
      assert.strictEqual(values.scrollY.accelerate, undefined);
    });

    test('does not set accelerate when ScrollTimeline is not supported', async function (assert) {
      supportsFlags.scrollTimeline = false;
      let values!: ScrollValues;
      class Demo extends Component {
        values = (values = useScroll(this));
      }
      await render(<template><Demo /></template>);

      assert.strictEqual(values.scrollXProgress.accelerate, undefined);
      assert.strictEqual(values.scrollYProgress.accelerate, undefined);
    });

    test('sets accelerate when ViewTimeline is supported and target uses recognised offset', async function (assert) {
      supportsFlags.viewTimeline = true;
      let values!: ScrollValues;
      class Demo extends Component {
        target = createRef();
        values = (values = useScroll(this, {
          target: this.target,
          offset: [
            [0, 1],
            [1, 1],
          ],
        }));
        <template>
          <div {{this.target}}></div>
        </template>
      }
      await render(<template><Demo /></template>);

      assert.ok(values.scrollXProgress.accelerate);
      assert.ok(values.scrollYProgress.accelerate);
    });

    test('does not set accelerate when target uses unrecognised offset', async function (assert) {
      supportsFlags.viewTimeline = true;
      let values!: ScrollValues;
      class Demo extends Component {
        target = createRef();
        values = (values = useScroll(this, {
          target: this.target,
          offset: ['start center', 'end start'],
        }));
        <template>
          <div {{this.target}}></div>
        </template>
      }
      await render(<template><Demo /></template>);

      assert.strictEqual(values.scrollXProgress.accelerate, undefined);
      assert.strictEqual(values.scrollYProgress.accelerate, undefined);
    });

    test('accelerate factory attaches the animation to a scroll timeline on its axis', async function (assert) {
      supportsFlags.scrollTimeline = true;
      let values!: ScrollValues;
      class Demo extends Component {
        values = (values = useScroll(this, { axis: 'x' }));
      }
      await render(<template><Demo /></template>);

      const attached: { timeline?: { axis?: string } }[] = [];
      const mockAnimation = {
        attachTimeline: (options: { timeline?: { axis?: string } }) => {
          attached.push(options);
          return () => {};
        },
      } as unknown as AnimationPlaybackControls;
      const stop = (
        values.scrollXProgress.accelerate as unknown as {
          factory: (a: AnimationPlaybackControls) => () => void;
        }
      ).factory(mockAnimation);

      await waitUntil(() => attached.length > 0);
      assert.strictEqual(attached[0]!.timeline?.axis, 'x');
      stop();
    });
  });
});

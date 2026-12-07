// A representative subset of framer-motion/src/animation/animate/__tests__/animate.test.tsx
// and render/dom/scroll/__tests__/index.test.ts (MIT), proving Motion's vanilla API works
// when imported from 'ember-motion'. Those suites test motion-dom itself, so only a
// smoke-level subset is ported, using real elements and real layout.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { frame, visualElementStore, VisualElement } from 'motion-dom';
import { MotionGlobalConfig } from 'motion-utils';
import {
  animate,
  inView,
  mix,
  motion,
  motionValue,
  scroll,
  spring,
  stagger,
  transform,
  useMotionValue,
  type MotionValue,
} from 'ember-motion';

const duration = 0.001;

const nextFrame = () =>
  new Promise<void>((resolve) => frame.postRender(() => resolve()));

module('ported(react) vanilla | animate', function (hooks) {
  setupRenderingTest(hooks);

  let div: HTMLDivElement;
  hooks.beforeEach(function () {
    div = document.createElement('div');
    this.element.appendChild(div);
  });

  test('animates sequences as a timeline', async function (assert) {
    const a = motionValue(0);
    const b = motionValue(0);
    const animation = animate([
      [a, 100, { duration: 0.05 }],
      [b, 100, { duration: 0.05 }],
    ]);

    // A Timeline (not exported by `motion`), which can be added to.
    assert.strictEqual(typeof animation.add, 'function');
    assert.true(Math.abs(animation.duration - 0.1) < 0.005);
    await animation;
    assert.strictEqual(a.get(), 100);
    assert.strictEqual(b.get(), 100);
  });

  test('returns a timeline that plays its animations directly', async function (assert) {
    const v = motionValue(0);
    const animation = animate(v, 100, { duration: 0.05 });

    assert.strictEqual(typeof animation.add, 'function');
    assert.strictEqual(animation.duration, 0.05);
    await animation;
    assert.strictEqual(v.get(), 100);
  });

  test('can be added to after it starts', async function (assert) {
    const a = motionValue(0);
    const b = motionValue(0);
    const animation = animate(a, 100, { duration: 1, ease: 'linear' });

    animation.pause();
    animation.time = 0.5;
    animation.add([b, 100, { duration: 1, ease: 'linear' }]);

    assert.strictEqual(animation.duration, 2);
    assert.true(Math.abs(animation.time - 0.5) < 0.005);

    animation.time = 1.5;
    await nextFrame();
    assert.strictEqual(a.get(), 100);
    assert.strictEqual(b.get(), 50);
  });

  test('correctly animates MotionValues', async function (assert) {
    let x!: MotionValue<number>;
    class Demo extends Component {
      x = (x = useMotionValue(0));
      <template><motion.div @style={{hash x=this.x}} /></template>
    }
    await render(<template><Demo /></template>);
    const element = this.element.firstElementChild as HTMLElement;

    await new Promise<void>((resolve) => {
      animate(x, 200, { duration: 0.1, onComplete: () => resolve() });
    });
    await nextFrame();

    assert.strictEqual(x.get(), 200);
    assert.strictEqual(element.style.transform, 'translateX(200px)');
  });

  test('correctly animates normal values', async function (assert) {
    const latest = await new Promise<number>((resolve) => {
      let value = 0;
      animate(0, 200, {
        duration: 0.1,
        onUpdate: (v) => (value = v),
        onComplete: () => resolve(value),
      });
    });
    assert.strictEqual(latest, 200);
  });

  test('correctly hydrates keyframes null with current MotionValue', async function (assert) {
    const x = motionValue(100);
    const output: number[] = [];
    x.on('change', (v) => output.push(v));
    await new Promise<void>((resolve) => {
      animate(x, [null, 50], { duration: 0.1, onComplete: () => resolve() });
    });
    // Animating from 0 would produce values below 50.
    assert.strictEqual(output.filter((v) => v < 50).length, 0);
  });

  test('Applies target keyframe when animation has finished', async function (assert) {
    await animate(div, { opacity: 0.6 }, {
      duration,
      x: {},
      '--css-var': {},
    } as never);
    assert.strictEqual(getComputedStyle(div).opacity, '0.6');
  });

  test('Works with multiple elements', async function (assert) {
    const div2 = document.createElement('div');
    this.element.appendChild(div2);
    await animate([div, div2], { opacity: 0.6 }, { duration });
    assert.strictEqual(getComputedStyle(div).opacity, '0.6');
    assert.strictEqual(getComputedStyle(div2).opacity, '0.6');
  });

  for (const [repeat, repeatType, expected] of [
    [0, undefined, '0.5'],
    [1, 'reverse', '0.2'],
    [2, 'reverse', '0.5'],
    [1, 'mirror', '0.2'],
    [2, 'mirror', '0.5'],
  ] as const) {
    test(`Applies final target keyframe when animation has finished${repeatType ? `, repeat: ${repeatType}${repeat === 2 ? ' even' : ''}` : ''}`, async function (assert) {
      await animate(
        div,
        { opacity: [0.2, 0.5] },
        { duration, repeat, repeatType },
      );
      assert.strictEqual(getComputedStyle(div).opacity, expected);
    });
  }

  test('Skips animations', async function (assert) {
    MotionGlobalConfig.skipAnimations = true;
    try {
      animate(div, { opacity: [0.2, 0.5] }, { duration: 1 });
      await new Promise((resolve) => setTimeout(resolve, 100));
    } finally {
      MotionGlobalConfig.skipAnimations = false;
    }
    assert.strictEqual(getComputedStyle(div).opacity, '0.5');
  });

  test('time sets and gets time', function (assert) {
    const animation = animate(div, { x: 100 }, { duration: 10 });
    assert.strictEqual(animation.time, 0);
    animation.time = 5;
    assert.strictEqual(animation.time, 5);
    animation.stop();
  });

  test('.time can be set to duration', async function (assert) {
    div.style.opacity = '0';
    const animation = animate(div, { opacity: 0.5 }, { duration: 1 });
    animation.pause();
    animation.time = 1;
    await new Promise((resolve) => setTimeout(resolve, 50));
    assert.strictEqual(getComputedStyle(div).opacity, '0.5');
  });

  test("animates through an element's existing VisualElement", async function (assert) {
    await render(<template><motion.div /></template>);
    const element = this.element.firstElementChild as HTMLElement;
    const visualElement = visualElementStore.get(element) as VisualElement;
    assert.ok(visualElement);

    const animation = animate(element, { x: 100 }, { duration });

    // The component's own value is driven, so it renders the transform
    assert.ok(visualElement.getValue('x'));
    await animation;
    await nextFrame();
    assert.strictEqual(element.style.transform, 'translateX(100px)');
  });

  test("animates a VisualElement's transform from its initial value", async function (assert) {
    await render(<template><motion.div @initial={{hash x=50}} /></template>);
    const element = this.element.firstElementChild as HTMLElement;

    const animation = animate(
      element,
      { x: 150 },
      { duration: 10, ease: 'linear' },
    );
    await nextFrame();
    await nextFrame();

    const x = (visualElementStore.get(element) as VisualElement)
      .getValue('x')!
      .get() as number;
    assert.true(x >= 50, `${x} >= 50`);
    assert.true(x < 55, `${x} < 55`);
    animation.stop();
  });

  test('Progress callback receives interpolated values', async function (assert) {
    const values: number[] = [];
    await animate(
      [
        [div, { opacity: 1 }, { duration: 0.1 }],
        [(p: number) => values.push(p), { duration: 0.1 }],
      ],
      { defaultTransition: { ease: 'linear' } },
    );
    assert.true(values.length > 0);
    assert.strictEqual(values[values.length - 1], 1);
    assert.true(values.every((v) => v >= 0 && v <= 1));
  });

  test('Object animates', async function (assert) {
    const obj = { x: 100 };
    await animate(obj, { x: 200 }, { duration: 0.01 });
    assert.strictEqual(obj.x, 200);
  });

  test('Object animates in sequence', async function (assert) {
    const obj = { x: 100 };
    await animate([[obj, { x: 200 }, { duration: 0.01 }]]);
    assert.strictEqual(obj.x, 200);
  });

  test('sets motion value to target when animating non-animatable color with type: false', async function (assert) {
    const colorValue = motionValue('#000');
    await animate(colorValue, 'transparent', { type: false });
    await nextFrame();
    assert.strictEqual(colorValue.get(), 'transparent');
  });

  test('stagger delays each element', async function (assert) {
    const delays = [0, 1, 2, 3].map((i) => stagger(0.1)(i, 4));
    assert.deepEqual(
      delays.map((d) => Math.round(d * 100) / 100),
      [0, 0.1, 0.2, 0.3],
    );
    const fromLast = [0, 1, 2, 3].map((i) =>
      stagger(0.1, { from: 'last' })(i, 4),
    );
    assert.deepEqual(
      fromLast.map((d) => Math.round(d * 100) / 100),
      [0.3, 0.2, 0.1, 0],
    );

    const divs = [0, 1, 2].map(() => {
      const element = document.createElement('div');
      this.element.appendChild(element);
      return element;
    });
    await animate(divs, { opacity: 0.4 }, { duration, delay: stagger(0.01) });
    assert.true(
      divs.every((element) => getComputedStyle(element).opacity === '0.4'),
    );
  });

  test('spring settles at its target', function (assert) {
    const generator = spring({
      keyframes: [0, 100],
      stiffness: 300,
      damping: 30,
    });
    let state = generator.next(0);
    assert.strictEqual(state.value, 0);
    for (let t = 0; !state.done && t < 10000; t += 10)
      state = generator.next(t);
    assert.true(state.done);
    assert.strictEqual(state.value, 100);
  });

  test('transform and mix map values', function (assert) {
    assert.strictEqual(transform(0.5, [0, 1], [0, 100]), 50);
    assert.strictEqual(transform([0, 100], [1, 0])(25), 0.75);
    assert.strictEqual(mix(0, 100, 0.5), 50);
    assert.strictEqual(mix('#000', '#fff')(0.5), 'rgba(180, 180, 180, 1)');
  });
});

module('ported(react) vanilla | scroll', function (hooks) {
  setupRenderingTest(hooks);

  /**
   * A scrollable container with hidden scrollbars, so its client size is
   * exactly the size set.
   */
  const createContainer = (
    root: Element,
    { width, height, scrollWidth, scrollHeight }: Record<string, number>,
  ) => {
    const container = document.createElement('div');
    container.style.cssText = `position: relative; overflow: scroll; scrollbar-width: none; width: ${width}px; height: ${height}px`;
    const content = document.createElement('div');
    content.style.cssText = `width: ${scrollWidth ?? width}px; height: ${scrollHeight ?? height}px`;
    container.appendChild(content);
    root.appendChild(container);
    return container;
  };

  /**
   * Registers a progress-only callback alongside a (progress, info)
   * callback, and returns both readings.
   */
  function trackProgress(options: Parameters<typeof scroll>[1] = {}) {
    const latest = { progress: -1, infoProgress: -1 };
    const axis = (options as { axis?: 'x' | 'y' }).axis ?? 'y';
    const stopProgress = scroll((p: number) => {
      latest.progress = p;
    }, options);
    const stopInfo = scroll(
      (_p: number, info: Record<'x' | 'y', { progress: number }>) => {
        latest.infoProgress = info[axis].progress;
      },
      options,
    );
    return {
      latest,
      stop: () => {
        stopProgress();
        stopInfo();
      },
    };
  }

  const near = (a: number, b: number) => Math.abs(a - b) < 0.00001;

  test('Element container.', async function (assert) {
    const container = createContainer(this.element, {
      width: 100,
      height: 100,
      scrollHeight: 1000,
    });
    const { latest, stop } = trackProgress({ container });

    for (const [scrollTop, expected] of [
      [0, 0],
      [450, 0.5],
      [900, 1],
    ] as const) {
      container.scrollTop = scrollTop;
      await waitUntil(() => near(latest.progress, expected));
      assert.true(
        near(latest.progress, expected),
        `${latest.progress} ~ ${expected}`,
      );
      await waitUntil(() => latest.infoProgress === latest.progress);
      assert.strictEqual(latest.progress, latest.infoProgress);
    }
    stop();
  });

  test('Element container, x axis.', async function (assert) {
    const container = createContainer(this.element, {
      width: 100,
      height: 100,
      scrollWidth: 500,
    });
    const { latest, stop } = trackProgress({ container, axis: 'x' });

    container.scrollLeft = 100;
    await waitUntil(() => near(latest.progress, 0.25));
    assert.true(near(latest.progress, 0.25));
    await waitUntil(() => latest.infoProgress === latest.progress);
    assert.strictEqual(latest.progress, latest.infoProgress);
    stop();
  });

  test('Target in an element container.', async function (assert) {
    const container = createContainer(this.element, {
      width: 100,
      height: 100,
      scrollHeight: 1000,
    });
    const target = document.createElement('div');
    target.style.cssText =
      'position: absolute; top: 100px; left: 0; width: 10px; height: 200px';
    container.appendChild(target);

    const { latest, stop } = trackProgress({
      container,
      target,
      offset: [
        [0, 1],
        [1, 1],
      ],
    });

    for (const [scrollTop, expected] of [
      [0, 0],
      [100, 0.5],
      [150, 0.75],
      [200, 1],
    ] as const) {
      container.scrollTop = scrollTop;
      await waitUntil(() => near(latest.progress, expected));
      assert.true(
        near(latest.progress, expected),
        `${latest.progress} ~ ${expected}`,
      );
    }
    stop();
  });

  test('stops tracking when stopped', async function (assert) {
    const container = createContainer(this.element, {
      width: 100,
      height: 100,
      scrollHeight: 1000,
    });
    const { latest, stop } = trackProgress({ container });
    container.scrollTop = 450;
    await waitUntil(() => near(latest.progress, 0.5));
    stop();
    container.scrollTop = 900;
    await new Promise((resolve) => setTimeout(resolve, 100));
    assert.true(near(latest.progress, 0.5));
  });
});

module('ported(react) vanilla | inView', function (hooks) {
  setupRenderingTest(hooks);

  test('fires when an element enters and leaves the viewport', async function (assert) {
    const element = document.createElement('div');
    element.style.cssText =
      'position: fixed; top: 0; left: 0; width: 10px; height: 10px';
    this.element.appendChild(element);

    const events: string[] = [];
    const stop = inView(element, () => {
      events.push('enter');
      return () => events.push('leave');
    });

    await waitUntil(() => events.length === 1, { timeout: 2000 });
    element.style.top = '300vh';
    await waitUntil(() => events.length === 2, { timeout: 2000 });
    assert.deepEqual(events, ['enter', 'leave']);
    stop();
  });
});

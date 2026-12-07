// Ported from framer-motion/src/animation/hooks/__tests__/use-animate.test.tsx and
// animation/hooks/__tests__/use-scope-motion.test.tsx (MIT)
//
// `useAnimate(this)` returns `[scope, animate]`; the scope is a ref used as
// a modifier. React calls `animate` in an effect after mounting; here the
// tests call it after `render()`.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { delay, hover, motionValue, scopeMotion } from 'motion-dom';
import {
  animate as globalAnimate,
  createRef,
  MotionConfig,
  useAnimate,
  useScopeMotion,
  type ScopeMotionState,
} from 'ember-motion';
import { wait } from './-utils.ts';

type Animate = ReturnType<typeof useAnimate<HTMLElement>>[1];
type Scope = ReturnType<typeof useAnimate<HTMLElement>>[0];

module('ported(react) hooks | useAnimate', function (hooks) {
  setupRenderingTest(hooks);

  class Show {
    @tracked show = true;
  }

  /** Renders a component with `useAnimate` (optionally inside `wrap`). */
  const setup = async (
    options: { config?: object; children?: boolean } = {},
  ) => {
    let scope!: Scope;
    let animate!: Animate;
    const state = new Show();
    class Demo extends Component {
      animated = useAnimate(this);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        [scope, animate] = this.animated;
      }
      get scope() {
        return this.animated[0];
      }
      <template>
        <div {{this.scope}}>
          {{#if options.children}}<div></div><div></div>{{/if}}
        </div>
      </template>
    }
    const config = options.config as
      | {
          reducedMotion?: 'user' | 'always' | 'never';
          skipAnimations?: boolean;
        }
      | undefined;
    if (config) {
      await render(
        <template>
          {{#if state.show}}
            <MotionConfig
              @reducedMotion={{config.reducedMotion}}
              @skipAnimations={{config.skipAnimations}}
            ><Demo /></MotionConfig>
          {{/if}}
        </template>,
      );
    } else {
      await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    }
    const unmount = async () => {
      state.show = false;
      await settled();
    };
    return { scope, animate, unmount };
  };

  test('Types work as expected', async function (assert) {
    const { scope, animate } = await setup();
    /**
     * Motion throws for a selector that matches nothing only in development
     * builds; either way, selectors resolve inside the scope, so nothing
     * outside it (like the scope element itself) is animated.
     */
    try {
      animate('div', { opacity: 0.5 }, { duration: 0 });
    } catch {
      // Development builds throw "No valid elements provided."
    }
    await new Promise((resolve) => requestAnimationFrame(resolve));
    assert.strictEqual(scope.current!.style.opacity, '');

    await animate(scope.current, { opacity: 0.5 }, { duration: 0 });
    assert.strictEqual(scope.current!.style.opacity, '0.5');
  });

  test('Animations removed from scope when finished', async function (assert) {
    const { scope, animate } = await setup();
    // The element is already at opacity 1 in a real browser.
    const animation = animate(
      scope.current,
      { opacity: 0.5 },
      { duration: 0.1 },
    );

    await new Promise((resolve) => requestAnimationFrame(resolve));
    assert.strictEqual(scope.animations.length, 1);

    await animation.finished;
    await new Promise((resolve) => requestAnimationFrame(resolve));
    assert.strictEqual(scope.animations.length, 0);
    animation.stop();
  });

  test('Animates provided animation', async function (assert) {
    const { scope, animate } = await setup();
    await animate(scope.current, { opacity: 0.5 }, { duration: 0.1 });
    assert.strictEqual(scope.current!.style.opacity, '0.5');
  });

  test('Stops animations when unmounted', async function (assert) {
    let frameCount = 0;
    let frameCountAtUnmount = 0;
    const { scope, animate, unmount } = await setup();
    await new Promise<void>((resolve) => {
      animate(
        scope.current,
        { opacity: 0.5 },
        {
          duration: 20,
          onUpdate: () => {
            frameCount++;
            if (frameCount === 3) {
              // React unmounts synchronously; Ember tears down on settle.
              void unmount().then(() => {
                frameCountAtUnmount = frameCount;
                setTimeout(resolve, 50);
              });
            }
          },
        },
      );
    });
    assert.true(frameCountAtUnmount >= 3);
    assert.strictEqual(frameCount, frameCountAtUnmount);
  });

  test('Stops an animation played again after finishing on unmount', async function (assert) {
    const x = motionValue(0);
    const { animate, unmount } = await setup();
    const animation = animate(x, 100, { duration: 0.1 });
    await animation;
    animation.time = 0;
    animation.play();
    await wait(20);

    await unmount();
    const stopped = x.get();
    await wait(50);
    assert.strictEqual(x.get(), stopped);
    assert.true(stopped < 100);
  });

  test("Sequences follow a scopeMotion() reduceMotion over useAnimate's, like single values", async function (assert) {
    const { scope, animate } = await setup({ children: true });
    const single = scope.current!.children[0] as HTMLDivElement;
    const sequence = scope.current!.children[1] as HTMLDivElement;
    scopeMotion(
      () => {
        animate(single, { x: 100 }, { duration: 10 });
        animate([[sequence, { x: 100 }, { duration: 10 }]]);
      },
      { transition: { reduceMotion: true } },
    );
    await wait(50);

    assert.strictEqual(single.style.transform, 'translateX(100px)');
    assert.strictEqual(sequence.style.transform, 'translateX(100px)');
  });

  test('Sequences follow MotionConfig reducedMotion', async function (assert) {
    const { scope, animate } = await setup({
      config: { reducedMotion: 'always' },
    });
    const element = scope.current!;
    animate([[element, { x: 100 }, { duration: 10 }]]);
    await wait(50);

    assert.strictEqual(element.style.transform, 'translateX(100px)');
  });

  test('Applies final value instantly when MotionConfig skipAnimations is true', async function (assert) {
    const { scope, animate } = await setup({
      config: { skipAnimations: true },
    });
    animate(scope.current, { opacity: 0.5 }, { duration: 10 });
    await wait(50);

    assert.strictEqual(scope.current!.style.opacity, '0.5');
    assert.strictEqual(scope.animations.length, 0);
  });
});

module('ported(react) hooks | useScopeMotion', function (hooks) {
  setupRenderingTest(hooks);

  const nextFrame = () =>
    new Promise((resolve) => requestAnimationFrame(resolve));

  class Show {
    @tracked show = true;
  }

  test('resolves selectors inside the ref', async function (assert) {
    class Demo extends Component {
      ref = createRef<HTMLDivElement>();
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        useScopeMotion(this, this.ref, () => {
          globalAnimate('.box', { opacity: 0.5 }, { duration: 0 });
        });
      }
      <template>
        <div {{this.ref}}><div class="box" data-testid="inside"></div></div>
      </template>
    }

    const outside = document.createElement('div');
    outside.className = 'box';
    document.body.appendChild(outside);

    await render(<template><Demo /></template>);
    await nextFrame();
    await nextFrame();

    assert.strictEqual(
      (this.element.querySelector('[data-testid="inside"]') as HTMLElement)
        .style.opacity,
      '0.5',
    );
    assert.strictEqual(outside.style.opacity, '');
    outside.remove();
  });

  test('cancels the scope on unmount', async function (assert) {
    let delayed = 0;
    let element: HTMLElement | null = null;
    const state = new Show();

    class Demo extends Component {
      ref = createRef<HTMLDivElement>();
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        useScopeMotion(this, this.ref, () => {
          element = this.ref.current;
          globalAnimate(this.ref.current, { x: 100 }, { duration: 10 });
          delay(() => delayed++, 1000);
        });
      }
      <template>
        <div style="color: red;" {{this.ref}}></div>
      </template>
    }

    await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    await nextFrame();
    await nextFrame();
    // Transforms may run on the compositor (WAAPI) rather than inline.
    assert.true(
      element!.style.transform !== '' || element!.getAnimations().length > 0,
    );

    state.show = false;
    await settled();
    await wait(1100);

    assert.strictEqual(delayed, 0);
    assert.strictEqual(element!.getAttribute('style'), 'color: red;');
  });

  test('reruns setup when restarted (React: when deps change)', async function (assert) {
    const calls: number[] = [];
    let cleanups = 0;
    let value = 1;
    let scope!: ScopeMotionState;

    class Demo extends Component {
      ref = createRef<HTMLDivElement>();
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        scope = useScopeMotion(this, this.ref, () => {
          calls.push(value);
          return () => cleanups++;
        });
      }
      <template>
        <div {{this.ref}}></div>
      </template>
    }

    await render(<template><Demo /></template>);
    assert.strictEqual(calls.length, 1);

    value = 2;
    scope.restart();
    assert.strictEqual(cleanups, 1);
    assert.strictEqual(calls[calls.length - 1], 2);
  });

  test('returns the current scope for event handlers', async function (assert) {
    let scope!: ScopeMotionState;
    const state = new Show();
    class Demo extends Component {
      ref = createRef<HTMLDivElement>();
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        scope = useScopeMotion(this, this.ref, () => {});
      }
      <template>
        <div {{this.ref}}></div>
      </template>
    }

    await render(<template>{{#if state.show}}<Demo />{{/if}}</template>);
    const current = scope.current!;
    assert.strictEqual(current.state, 'active');

    const stopHover = current.run(() => hover(document.body, () => {}));
    assert.strictEqual(typeof stopHover, 'function');

    state.show = false;
    await settled();
    assert.strictEqual(current.state, 'cancelled');
    assert.strictEqual(scope.current, null);
  });
});

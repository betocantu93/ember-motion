// Ported from framer-motion/src/utils/__tests__/use-in-view.test.tsx and
// utils/__tests__/mock-intersection-observer.ts (MIT)
//
// React's `useInView` returns a boolean; in Ember it returns tracked state,
// `{ isInView }`. As in the original, IntersectionObserver is replaced with
// a mock so entering and leaving can be driven exactly; the last test uses
// the real observer with real layout.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { htmlSafe } from '@ember/template';
import { tracked } from '@glimmer/tracking';
import { array } from '@ember/helper';
import { createRef, useInView } from 'ember-motion';

type MockEntry = { isIntersecting: boolean; target?: Element };
type MockCallback = (entries: MockEntry[]) => void;

let activeIntersectionObserver: MockCallback | undefined;
const getActiveObserver = () => activeIntersectionObserver;

class MockIntersectionObserver {
  callback: MockCallback;
  constructor(callback: MockCallback) {
    this.callback = callback;
  }
  observe(element: Element) {
    // Report entries for the observed element, as observers only hear
    // about the elements they observe.
    activeIntersectionObserver = (entries) =>
      this.callback(entries.map((entry) => ({ ...entry, target: element })));
  }
  unobserve() {
    activeIntersectionObserver = undefined;
  }
  disconnect() {
    activeIntersectionObserver = undefined;
  }
}

const enter = async () => {
  getActiveObserver()?.([{ isIntersecting: true }]);
  await settled();
};
const leave = async () => {
  getActiveObserver()?.([{ isIntersecting: false }]);
  await settled();
};

module('ported(react) hooks | useInView', function (hooks) {
  setupRenderingTest(hooks);

  let RealIntersectionObserver: typeof IntersectionObserver;
  hooks.beforeEach(function () {
    RealIntersectionObserver = window.IntersectionObserver;
    window.IntersectionObserver = MockIntersectionObserver as never;
    activeIntersectionObserver = undefined;
  });
  hooks.afterEach(function () {
    window.IntersectionObserver = RealIntersectionObserver;
    activeIntersectionObserver = undefined;
  });

  /** Records each distinct value the template renders, like a React effect. */
  const recorder = () => {
    const results: boolean[] = [];
    const record = (isInView: boolean) => {
      if (results[results.length - 1] !== isInView) results.push(isInView);
    };
    return { results, record };
  };

  test('Returns false on mount', async function (assert) {
    const { results, record } = recorder();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        <div {{this.ref}}>{{record this.inView.isInView}}</div>
      </template>
    }
    await render(<template><Demo /></template>);

    assert.deepEqual(results, [false]);
  });

  test('Can change initial value', async function (assert) {
    const { results, record } = recorder();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref, { initial: true });
      <template>
        <div {{this.ref}}>{{record this.inView.isInView}}</div>
      </template>
    }
    await render(<template><Demo /></template>);

    assert.deepEqual(results, [true]);
  });

  test('Returns true when element enters the viewport', async function (assert) {
    const { results, record } = recorder();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        <div {{this.ref}}>{{record this.inView.isInView}}</div>
      </template>
    }
    await render(<template><Demo /></template>);
    await enter();
    await enter();
    await enter();
    await enter();
    await enter();
    assert.deepEqual(results, [false, true]);
  });

  test('Returns false when element leaves the viewport', async function (assert) {
    const { results, record } = recorder();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        <div {{this.ref}}>{{record this.inView.isInView}}</div>
      </template>
    }
    await render(<template><Demo /></template>);
    await leave();
    await enter();
    await leave();
    await leave();
    await enter();
    await leave();
    assert.deepEqual(results, [false, true, false, true, false]);
  });

  test('Only triggers true once, if once is set', async function (assert) {
    const { results, record } = recorder();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref, { once: true });
      <template>
        <div {{this.ref}}>{{record this.inView.isInView}}</div>
      </template>
    }
    await render(<template><Demo /></template>);
    await leave();
    await enter();
    await leave();
    await leave();
    await enter();
    await leave();
    assert.deepEqual(results, [false, true]);
  });

  class Show {
    @tracked show: boolean;
    constructor(show: boolean) {
      this.show = show;
    }
  }

  test('Observes an element whose ref attaches after mount', async function (assert) {
    const { results, record } = recorder();
    const state = new Show(false);
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        {{record this.inView.isInView}}
        {{#if state.show}}<div {{this.ref}}></div>{{/if}}
      </template>
    }
    await render(<template><Demo /></template>);
    assert.strictEqual(getActiveObserver(), undefined);

    state.show = true;
    await settled();
    await enter();
    assert.deepEqual(results, [false, true]);
  });

  test('Stops observing a removed element and observes it once re-added', async function (assert) {
    const { results, record } = recorder();
    const state = new Show(true);
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        {{record this.inView.isInView}}
        {{#if state.show}}<div {{this.ref}}></div>{{/if}}
      </template>
    }
    await render(<template><Demo /></template>);
    await enter();

    state.show = false;
    await settled();
    assert.strictEqual(getActiveObserver(), undefined);

    state.show = true;
    await settled();
    assert.notStrictEqual(getActiveObserver(), undefined);
    await enter();
    await leave();

    assert.deepEqual(results, [false, true, false, true, false]);
  });

  test('Resets to false when the observed element is swapped', async function (assert) {
    const { results, record } = recorder();
    class Id {
      @tracked id = 'a';
    }
    const state = new Id();
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        {{record this.inView.isInView}}
        {{#each (array state.id) key="@identity" as |id|}}
          <div id={{id}} {{this.ref}}></div>
        {{/each}}
      </template>
    }
    await render(<template><Demo /></template>);
    await enter();

    state.id = 'b';
    await settled();
    assert.notStrictEqual(getActiveObserver(), undefined);

    assert.deepEqual(results, [false, true, false]);
  });

  test('once: stays true and stops observing when the element is removed', async function (assert) {
    const { results, record } = recorder();
    const state = new Show(true);
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref, { once: true });
      <template>
        {{record this.inView.isInView}}
        {{#if state.show}}<div {{this.ref}}></div>{{/if}}
      </template>
    }
    await render(<template><Demo /></template>);
    await enter();

    state.show = false;
    await settled();
    state.show = true;
    await settled();
    assert.strictEqual(getActiveObserver(), undefined);

    assert.deepEqual(results, [false, true]);
  });

  test("Doesn't render again on mount or rerender", async function (assert) {
    let renders = 0;
    const count = (isInView: boolean) => {
      renders++;
      return isInView;
    };
    const state = new Show(true);
    class Demo extends Component {
      ref = createRef();
      inView = useInView(this, this.ref);
      <template>
        <div {{this.ref}}>{{count this.inView.isInView}}</div>
        {{if state.show "a" "b"}}
      </template>
    }
    await render(<template><Demo /></template>);

    // An unrelated re-render doesn't re-read isInView either.
    state.show = false;
    await settled();

    assert.strictEqual(renders, 1);
  });
});

module(
  'ported(react) hooks | useInView (real IntersectionObserver)',
  function (hooks) {
    setupRenderingTest(hooks);

    test('tracks an element moving in and out of the viewport', async function (assert) {
      class Position {
        @tracked outside = true;
      }
      const state = new Position();
      let demo!: Demo;
      class Demo extends Component {
        ref = createRef();
        inView = useInView(this, this.ref);
        constructor(owner: unknown, args: object) {
          super(owner as never, args);
          demo = this;
        }
        get style() {
          return htmlSafe(
            state.outside
              ? 'position: fixed; top: 300vh; width: 10px; height: 10px'
              : 'position: fixed; top: 0; width: 10px; height: 10px',
          );
        }
        <template>
          <div style={{this.style}} {{this.ref}}></div>
        </template>
      }
      await render(<template><Demo /></template>);
      await new Promise((resolve) => setTimeout(resolve, 50));
      assert.false(demo.inView.isInView);

      state.outside = false;
      await waitUntil(() => demo.inView.isInView, { timeout: 2000 });
      assert.true(demo.inView.isInView);

      state.outside = true;
      await waitUntil(() => !demo.inView.isInView, { timeout: 2000 });
      assert.false(demo.inView.isInView);
    });
  },
);

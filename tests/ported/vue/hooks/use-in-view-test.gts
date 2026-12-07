// Ported from motion-vue/packages/motion/src/utils/__tests__/use-in-view.test.ts (MIT)
//
// The Vue suite mocks `inView()`; Ember can't mock ES module exports, so
// IntersectionObserver is replaced with a mock instead, recording the
// callback for each observed element.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array } from '@ember/helper';
import { createRef, useInView } from 'ember-motion';

type Callback = (
  entries: { isIntersecting: boolean; target: Element }[],
) => void;

module('ported(vue) hooks | useInView', function (hooks) {
  setupRenderingTest(hooks);

  const enters = new Map<Element, () => void>();
  let RealIntersectionObserver: typeof IntersectionObserver;

  hooks.beforeEach(function () {
    enters.clear();
    RealIntersectionObserver = window.IntersectionObserver;
    window.IntersectionObserver = class {
      callback: Callback;
      constructor(callback: Callback) {
        this.callback = callback;
      }
      observe(element: Element) {
        enters.set(element, () =>
          this.callback([{ isIntersecting: true, target: element }]),
        );
      }
      unobserve() {}
      disconnect() {}
    } as never;
  });
  hooks.afterEach(function () {
    window.IntersectionObserver = RealIntersectionObserver;
  });

  test('resets when the observed element is removed or replaced', async function (assert) {
    class State {
      @tracked show = true;
      @tracked key = 0;
    }
    const state = new State();
    let demo!: Demo;
    class Demo extends Component {
      root = createRef();
      isInView = useInView(this, this.root);
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        demo = this;
      }
      <template>
        {{#if state.show}}
          {{#each (array state.key) key="@identity"}}<div
              {{this.root}}
            ></div>{{/each}}
        {{else}}
          <span></span>
        {{/if}}
      </template>
    }
    await render(<template><Demo /></template>);

    const first = demo.root.current!;
    enters.get(first)!();
    assert.true(demo.isInView.isInView);

    state.key = 1;
    await settled();
    assert.notStrictEqual(demo.root.current, first);
    assert.false(demo.isInView.isInView);

    enters.get(demo.root.current!)!();
    assert.true(demo.isInView.isInView);
    state.show = false;
    await settled();
    assert.false(demo.isInView.isInView);
  });
});

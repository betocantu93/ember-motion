// Ported from motion-vue/packages/motion/src/animation/hooks/__tests__/use-scope-motion.test.ts (MIT)
//
// The Vue suite mocks `scopeMotion()` and re-runs setup when a reactive
// options ref changes. Here the real `scopeMotion()` runs, and the Ember
// idiom for re-running is `scope.restart()`.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import type { MotionScope } from 'motion-dom';
import {
  animate,
  createRef,
  useScopeMotion,
  type ScopeMotionState,
} from 'ember-motion';

module('ported(vue) hooks | useScopeMotion', function (hooks) {
  setupRenderingTest(hooks);

  test('scopes setup to the element and cancels on restart and unmount', async function (assert) {
    const scopes: MotionScope[] = [];
    let returnedScope!: ScopeMotionState;
    class Show {
      @tracked show = true;
    }
    const state = new Show();

    class Demo extends Component {
      root = createRef<HTMLDivElement>();
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        returnedScope = useScopeMotion(
          this,
          this.root,
          (scope) => {
            scopes.push(scope);
            // Selectors resolve inside the root element.
            animate('.item', { opacity: 0.5 }, { duration: 0 });
          },
          { transition: { duration: 1 } },
        );
      }
      <template>
        <div {{this.root}}><div class="item"></div></div>
      </template>
    }

    await render(
      <template>
        <div class="item outside"></div>
        {{#if state.show}}<Demo />{{/if}}
      </template>,
    );
    await new Promise((resolve) => requestAnimationFrame(resolve));

    assert.strictEqual(scopes.length, 1);
    assert.strictEqual(returnedScope.current, scopes[0]);
    assert.strictEqual(scopes[0]!.state, 'active');
    assert.strictEqual(
      (this.element.querySelector('.outside') as HTMLElement).style.opacity,
      '',
    );

    returnedScope.restart();
    assert.strictEqual(scopes[0]!.state, 'cancelled');
    assert.strictEqual(scopes.length, 2);
    assert.strictEqual(returnedScope.current, scopes[1]);

    state.show = false;
    await settled();
    assert.strictEqual(scopes[1]!.state, 'cancelled');
    assert.strictEqual(returnedScope.current, null);
  });
});

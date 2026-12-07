/**
 * Ported from motion-v src/features/gestures/press/__tests__/press.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { Motion } from 'ember-motion';

const el = () =>
  document.querySelector('[data-testid="motion"]') as HTMLElement;

module('vue | gestures | press gesture', function (hooks) {
  setupRenderingTest(hooks);

  // Skipped upstream because happy-dom has no offsetHeight; Chrome does.
  test('adds tabindex=0 when whilePress is set', async function (assert) {
    await render(
      <template>
        <Motion data-testid="motion" @whilePress={{hash scale=0.9}} />
      </template>,
    );
    assert.strictEqual(el().tabIndex, 0);
  });

  test('does not add tabindex when whilePress is not set', async function (assert) {
    await render(<template><Motion data-testid="motion" /></template>);
    assert.strictEqual(el().tabIndex, -1);
  });
});

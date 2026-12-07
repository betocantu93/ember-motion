/**
 * Ported from motion-v (MIT):
 * packages/motion/src/components/__tests__/use-presence.test.ts
 *
 * motion-v's `usePresence({ element, onExit, onEnter })` maps to
 * `usePresence({ onExit })`; the element is the one the handle is on.
 */

import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import Component from '@glimmer/component';
import { AnimatePresence, usePresence } from 'ember-motion';
import { until } from '../../react/presence-layout/-utils.ts';

class Visible {
  @tracked isVisible = true;
}

function createExiting() {
  let finish!: () => void;
  const calls = { onExit: 0, unmounted: 0 };
  class Exiting extends Component {
    presence = usePresence({
      onExit: () => {
        calls.onExit++;
        return new Promise<void>((resolve) => (finish = resolve));
      },
    });
    willDestroy() {
      super.willDestroy();
      calls.unmounted++;
    }
    <template>
      <div class="exiting" {{this.presence}}></div>
    </template>
  }
  return { Exiting, calls, finish: () => finish() };
}

module('ported | vue | usePresence', function (hooks) {
  setupRenderingTest(hooks);

  test('keeps the element until its exit resolves', async function (assert) {
    const { Exiting, calls, finish } = createExiting();
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence>{{#if s.isVisible}}<Exiting />{{/if}}</AnimatePresence>
      </template>,
    );

    s.isVisible = false;
    await settled();
    assert.strictEqual(calls.onExit, 1);
    assert.strictEqual(calls.unmounted, 1);
    assert.dom('.exiting').exists();

    finish();
    await until(() => !document.querySelector('.exiting'));
    assert.dom('.exiting').doesNotExist();
  });

  test('does nothing outside an AnimatePresence', async function (assert) {
    const { Exiting, calls } = createExiting();
    const s = new Visible();
    await render(<template>{{#if s.isVisible}}<Exiting />{{/if}}</template>);
    s.isVisible = false;
    await settled();
    assert.strictEqual(calls.onExit, 0);
    assert.dom('.exiting').doesNotExist();
  });

  test('stops tracking a component that unmounted without exiting', async function (assert) {
    const { Exiting, calls } = createExiting();
    class S {
      @tracked showPresence = true;
    }
    const s = new S();
    await render(
      <template>
        {{#if s.showPresence}}<AnimatePresence><Exiting
            /></AnimatePresence>{{/if}}
      </template>,
    );
    s.showPresence = false;
    await settled();
    assert.strictEqual(calls.onExit, 0);
    assert.dom('.exiting').doesNotExist();
  });
});

/**
 * Ported from motion-v (MIT):
 * packages/motion/src/components/animate-presence/__tests__/exit-races.test.tsx
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { motion, AnimatePresence } from 'ember-motion';
import { until, wait } from '../../react/presence-layout/-utils.ts';

class Visible {
  @tracked show = true;
}

module('ported | vue | animatePresence exit races', function (hooks) {
  setupRenderingTest(hooks);

  test('keeps an element mounted when it is removed twice before its exit finishes', async function (assert) {
    // motion-v hides it with v-show, then removes it from v-for. Ember has
    // no v-show; removing the list item while its parent block also goes
    // is the closest race.
    let calls = 0;
    const onExitComplete = () => calls++;
    class S {
      @tracked shown = true;
      @tracked items = [0];
    }
    const s = new S();
    await render(
      <template>
        <AnimatePresence @onExitComplete={{onExitComplete}}>
          {{#if s.shown}}
            {{#each s.items as |item|}}
              <motion.div
                class="item"
                data-item={{item}}
                @initial={{hash opacity=1}}
                @animate={{hash opacity=1}}
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.3}}
              />
            {{/each}}
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await wait(50);
    const el = document.querySelector('.item')!;

    s.shown = false;
    await settled();
    s.items = [];
    await settled();
    await wait(50);

    assert.true(el.isConnected);
    assert.strictEqual(calls, 0);

    await until(() => !el.isConnected);
    assert.strictEqual(calls, 1);
  });

  test('fires onExitComplete once when sibling motion children leave together', async function (assert) {
    let calls = 0;
    const onExitComplete = () => calls++;
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence @onExitComplete={{onExitComplete}}>
          {{#if s.show}}
            <motion.div
              class="a"
              @initial={{hash opacity=1}}
              @animate={{hash opacity=1}}
              @exit={{hash opacity=0}}
              @transition={{hash duration=0.05}}
            />
          {{/if}}
          {{#if s.show}}
            <motion.div
              class="b"
              @initial={{hash opacity=1}}
              @animate={{hash opacity=1}}
              @exit={{hash opacity=0}}
              @transition={{hash duration=0.05}}
            />
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await wait(20);
    s.show = false;
    await settled();
    await wait(200);
    assert.dom('.a').doesNotExist();
    assert.dom('.b').doesNotExist();
    assert.strictEqual(calls, 1);
  });

  test('waits for the motion sibling before firing onExitComplete in a mixed batch', async function (assert) {
    let calls = 0;
    const onExitComplete = () => calls++;
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence @onExitComplete={{onExitComplete}}>
          {{#if s.show}}
            <motion.div
              class="a"
              @initial={{hash opacity=1}}
              @animate={{hash opacity=1}}
              @exit={{hash opacity=0}}
              @transition={{hash duration=0.2}}
            />
          {{/if}}
          {{#if s.show}}
            <div class="plain">plain</div>
          {{/if}}
        </AnimatePresence>
      </template>,
    );
    await wait(20);
    s.show = false;
    await settled();
    await wait(50);
    assert.dom('.plain').doesNotExist();
    assert.strictEqual(calls, 0);

    await until(() => !document.querySelector('.a'));
    await wait(20);
    assert.strictEqual(calls, 1);
  });
});

import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { motion, AnimatePresence } from 'ember-motion';

const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

module('smoke', function (hooks) {
  setupRenderingTest(hooks);

  test('initial styles + animate', async function (assert) {
    await render(
      <template>
        <motion.div
          data-test
          id="a"
          @initial={{hash opacity=0 x=10}}
          @animate={{hash opacity=1 x=100}}
          @transition={{hash duration=0.05}}
        />
      </template>,
    );
    const el = document.getElementById('a')!;
    assert.strictEqual(el.tagName, 'DIV');
    await wait(200);
    assert.strictEqual(getComputedStyle(el).opacity, '1');
    assert.ok(
      el.style.transform.includes('translateX(100px)'),
      el.style.transform,
    );
  });

  test('modifier form', async function (assert) {
    await render(
      <template>
        <span
          id="b"
          {{motion
            initial=(hash scale=0.5)
            animate=(hash scale=2)
            transition=(hash duration=0.05)
          }}
        ></span>
      </template>,
    );
    await wait(200);
    assert.ok(
      document.getElementById('b')!.style.transform.includes('scale(2)'),
    );
  });

  test('exit', async function (assert) {
    class S {
      @tracked show = true;
    }
    const s = new S();
    let completed = false;
    const done = () => (completed = true);
    await render(
      <template>
        <div id="c"><AnimatePresence @onExitComplete={{done}}>{{#if
              s.show
            }}<motion.p
                id="p"
                @exit={{hash opacity=0}}
                @transition={{hash duration=0.1}}
              >hi</motion.p>{{/if}}</AnimatePresence></div>
      </template>,
    );
    s.show = false;
    await settled();
    assert.ok(document.getElementById('p'), 'still there while exiting');
    await wait(300);
    assert.notOk(document.getElementById('p'), 'removed');
    assert.true(completed);
  });
});

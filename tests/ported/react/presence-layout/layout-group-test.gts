/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/components/LayoutGroup/__tests__/LayoutGroup.test.tsx
 *
 * React reads LayoutGroupContext's id with a consumer component. In Ember
 * the consumer is a motion element with a layoutId: its projection node's
 * layoutId is namespaced with the group id (`<group id>-<layoutId>`).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { visualElementStore } from 'motion-dom';
import { motion, LayoutGroup } from 'ember-motion';

const groupIdOf = (id: string) => {
  const layoutId = visualElementStore.get(document.getElementById(id)!)!
    .projection!.options.layoutId as string;
  return layoutId.replace(/-?consumer$/, '');
};

module('ported | react | LayoutGroup', function (hooks) {
  setupRenderingTest(hooks);

  test("if it's the first LayoutGroup it sets the group id", async function (assert) {
    await render(
      <template>
        <LayoutGroup @id="a"><motion.div
            id="1"
            @layoutId="consumer"
          /></LayoutGroup>
      </template>,
    );
    assert.strictEqual(groupIdOf('1'), 'a');
  });

  test("if it's a nested LayoutGroup it appends to the group id", async function (assert) {
    await render(
      <template>
        <LayoutGroup @id="a">
          <LayoutGroup @id="b"><motion.div
              id="1"
              @layoutId="consumer"
            /></LayoutGroup>
        </LayoutGroup>
      </template>,
    );
    assert.strictEqual(groupIdOf('1'), 'a-b');
  });

  test("if the value of id is undefined, it doesn't change the group id", async function (assert) {
    await render(
      <template>
        <LayoutGroup @id="a">
          <LayoutGroup><motion.div id="1" @layoutId="consumer" /></LayoutGroup>
        </LayoutGroup>
      </template>,
    );
    assert.strictEqual(groupIdOf('1'), 'a');
  });

  test('if the parent group id is undefined, child LayoutGroups still append the group id', async function (assert) {
    await render(
      <template>
        <LayoutGroup @id="a">
          <LayoutGroup>
            <LayoutGroup @id="b"><motion.div
                id="1"
                @layoutId="consumer"
              /></LayoutGroup>
          </LayoutGroup>
        </LayoutGroup>
      </template>,
    );
    assert.strictEqual(groupIdOf('1'), 'a-b');
  });
});

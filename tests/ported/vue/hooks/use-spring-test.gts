// Ported from motion-vue/packages/motion/src/value/__tests__/use-spring.test.tsx (MIT)
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, waitUntil } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { motionValue, useSpring } from 'ember-motion';

module('ported(vue) hooks | useSpring', function (hooks) {
  setupRenderingTest(hooks);

  test('fires animationComplete on the returned motionValue when source changes', async function (assert) {
    let completed = 0;

    class Demo extends Component {
      constructor(owner: unknown, args: object) {
        super(owner as never, args);
        const source = motionValue(0);
        const springValue = useSpring(
          source,
          { stiffness: 500, damping: 20, restDelta: 0.001, restSpeed: 0.01 },
          this,
        );
        springValue.on('animationComplete', () => completed++);
        source.set(100);
      }
      <template>
        <div></div>
      </template>
    }

    await render(<template><Demo /></template>);

    // Wait for the spring animation to settle
    await waitUntil(() => completed > 0, { timeout: 3000 });
    assert.true(completed > 0);
  });
});

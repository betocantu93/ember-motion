// Ported from framer-motion/src/utils/__tests__/use-cycle.test.tsx (MIT)
//
// React's `useCycle` returns `[latest, cycle]`. In Ember it returns tracked
// state: `{ current, cycle() }`.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { click, render } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { useCycle } from 'ember-motion';

module('ported(react) hooks | useCycle', function (hooks) {
  setupRenderingTest(hooks);

  test('cycles through given states', async function (assert) {
    const results: number[] = [];
    const record = (latest: number) => {
      if (results[results.length - 1] !== latest) results.push(latest);
    };

    class Demo extends Component {
      state = useCycle(1, 2, 3, 4);
      onClick = () => this.state.cycle();
      <template>
        <div id="target" {{on "click" this.onClick}}>{{record
            this.state.current
          }}</div>
      </template>
    }

    await render(<template><Demo /></template>);
    await click('#target');
    await click('#target');
    await click('#target');
    await click('#target');

    assert.deepEqual(results, [1, 2, 3, 4, 1]);
  });

  test('jumps to a given index', async function (assert) {
    let result = 0;
    const record = (latest: number) => void (result = latest);

    class Demo extends Component {
      state = useCycle(1, 2, 3, 4);
      onClick = () => this.state.cycle(2);
      <template>
        <div id="target" {{on "click" this.onClick}}>{{record
            this.state.current
          }}</div>
      </template>
    }

    await render(<template><Demo /></template>);
    await click('#target');

    assert.strictEqual(result, 3);
  });

  test('is not functionally bound by the render cycle', async function (assert) {
    let result = 0;
    const record = (latest: number) => void (result = latest);

    class Demo extends Component {
      state = useCycle(1, 2, 3, 4);
      onClick = () => (this.state.cycle(), this.state.cycle());
      <template>
        <div id="target" {{on "click" this.onClick}}>{{record
            this.state.current
          }}</div>
      </template>
    }

    await render(<template><Demo /></template>);
    await click('#target');

    assert.strictEqual(result, 3);
  });
});

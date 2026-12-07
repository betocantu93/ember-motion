/**
 * Ported from framer-motion (MIT):
 * packages/framer-motion/src/components/AnimatePresence/__tests__/use-presence.test.tsx
 * packages/framer-motion/src/components/AnimatePresence/__tests__/use-presence-data.test.tsx
 *
 * React's `usePresence()` returns `[isPresent, safeToRemove]` from context.
 * ember-motion's `usePresence()` returns a handle that is also a modifier:
 * `<div {{this.presence}}>` attaches it to the presence child its element is
 * in, and `handle.safeToRemove` is set once that child starts to exit.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import Component from '@glimmer/component';
import {
  AnimatePresence,
  usePresence,
  usePresenceData,
  type PresenceHandle,
} from 'ember-motion';
import { container, wait } from './-utils.ts';

class Visible {
  @tracked isVisible = true;
}

/** The handles of the children rendered so far, latest last. */
let handles: PresenceHandle[] = [];
const latest = () => handles[handles.length - 1]!;

class Child extends Component {
  presence = usePresence();
  constructor(owner: never, args: object) {
    super(owner, args);
    handles.push(this.presence);
  }
  <template>
    <div {{this.presence}}></div>
  </template>
}

class ChildA extends Child {}
class ChildB extends Child {}

module('ported | react | usePresence', function (hooks) {
  setupRenderingTest(hooks);
  hooks.beforeEach(() => {
    handles = [];
  });

  test('Can defer unmounting', async function (assert) {
    const s = new Visible();
    await render(
      <template>
        <div id="c"><AnimatePresence>{{#if s.isVisible}}<Child
              />{{/if}}</AnimatePresence></div>
      </template>,
    );
    assert.true(latest().isPresent);
    assert.strictEqual(latest().safeToRemove, null);

    s.isVisible = false;
    await settled();
    assert.ok(container().firstElementChild, 'kept while exiting');
    assert.false(latest().isPresent);

    latest().safeToRemove!();
    await wait(50);
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Multiple children can exit', async function (assert) {
    const s = new Visible();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>{{#if s.isVisible}}<div><ChildA /><ChildB
                /></div>{{/if}}</AnimatePresence>
        </div>
      </template>,
    );
    const [a, b] = handles;
    s.isVisible = false;
    await settled();
    assert.ok(container().firstElementChild);

    a!.safeToRemove!();
    await wait(100);
    assert.ok(container().firstElementChild, 'waits for every child');

    b!.safeToRemove!();
    await wait(100);
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Multiple children can exit over multiple rerenders', async function (assert) {
    class S {
      @tracked isVisible = true;
      @tracked other = 0;
    }
    const s = new S();
    await render(
      <template>
        <div id="c">
          <AnimatePresence>{{#if s.isVisible}}<div><ChildA /><ChildB
                /></div>{{/if}}</AnimatePresence>
        </div>
        <span>{{s.other}}</span>
      </template>,
    );
    const [a, b] = handles;
    s.isVisible = false;
    await settled();

    a!.safeToRemove!();
    await wait(50);
    s.other++;
    await settled();
    await wait(50);
    assert.ok(container().firstElementChild);

    s.other++;
    await settled();
    b!.safeToRemove!();
    await wait(100);
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Calling safeToRemove multiple times only triggers exit once', async function (assert) {
    let count = 0;
    const onExitComplete = () => count++;
    const s = new Visible();
    await render(
      <template>
        <div id="c">
          <AnimatePresence @onExitComplete={{onExitComplete}}>{{#if
              s.isVisible
            }}<Child />{{/if}}</AnimatePresence>
        </div>
      </template>,
    );
    s.isVisible = false;
    await settled();

    const safeToRemove = latest().safeToRemove!;
    safeToRemove();
    safeToRemove();
    safeToRemove();
    await wait(150);
    assert.strictEqual(count, 1);
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Rapid rerenders during exit only triggers exit once', async function (assert) {
    let count = 0;
    const onExitComplete = () => count++;
    class S {
      @tracked isVisible = true;
      @tracked other = 0;
    }
    const s = new S();
    await render(
      <template>
        <div id="c">
          <AnimatePresence @onExitComplete={{onExitComplete}}>{{#if
              s.isVisible
            }}<Child />{{/if}}</AnimatePresence>
        </div>
        <span>{{s.other}}</span>
      </template>,
    );
    s.isVisible = false;
    await settled();
    for (let i = 0; i < 3; i++) {
      s.other++;
      await settled();
    }
    latest().safeToRemove!();
    await wait(150);
    assert.strictEqual(count, 1);
    assert.strictEqual(container().firstElementChild, null);
  });

  test('Component can exit again after re-entering', async function (assert) {
    let count = 0;
    const onExitComplete = () => count++;
    const s = new Visible();
    await render(
      <template>
        <div id="c">
          <AnimatePresence @onExitComplete={{onExitComplete}}>{{#if
              s.isVisible
            }}<Child />{{/if}}</AnimatePresence>
        </div>
      </template>,
    );
    s.isVisible = false;
    await settled();
    latest().safeToRemove!();
    await wait(50);
    assert.strictEqual(count, 1);
    assert.strictEqual(container().firstElementChild, null);

    s.isVisible = true;
    await settled();
    assert.ok(container().firstElementChild);

    s.isVisible = false;
    await settled();
    latest().safeToRemove!();
    await wait(50);
    assert.strictEqual(count, 2);
    assert.strictEqual(container().firstElementChild, null);
  });
});

module('ported | react | usePresenceData', function (hooks) {
  setupRenderingTest(hooks);

  test('returns custom data passed to AnimatePresence', async function (assert) {
    let data: PresenceHandle | undefined;
    class DataChild extends Component {
      presence = usePresenceData();
      constructor(owner: never, args: object) {
        super(owner, args);
        data = this.presence;
      }
      <template>
        <div id="test-div" {{this.presence}}></div>
      </template>
    }
    const s = new Visible();
    await render(
      <template>
        <AnimatePresence @custom={{0.5}}>{{#if s.isVisible}}<DataChild
            />{{/if}}</AnimatePresence>
      </template>,
    );
    // Glimmer doesn't re-render removed content, so read it from JS.
    assert.strictEqual(data!.custom, 0.5);
    assert.true(data!.isPresent);

    s.isVisible = false;
    await settled();
    assert.strictEqual(data!.custom, 0.5);
    assert.false(data!.isPresent);
    // useIsPresent/usePresenceData don't hold up removal.
    assert.strictEqual(document.getElementById('test-div'), null);
  });

  test('returns undefined when not within AnimatePresence', async function (assert) {
    const handle = usePresenceData();
    await render(
      <template>
        <div id="test-div" {{handle}}></div>
      </template>,
    );
    assert.strictEqual(handle.custom, undefined);
    assert.true(handle.isPresent);
  });
});

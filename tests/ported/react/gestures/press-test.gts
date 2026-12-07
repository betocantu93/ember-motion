/**
 * Ported from framer-motion src/gestures/__tests__/press.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { MotionConfig, motion, motionValue } from 'ember-motion';
import {
  drag,
  keyDown,
  keyUp,
  mockPagePoint,
  nextFrame,
  pointerDown,
  pointerEnter,
  pointerLeave,
  pointerUp,
  spy,
} from './-utils.ts';

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

const focusEvent = (element: Element) =>
  element.dispatchEvent(new FocusEvent('focus'));
const blurEvent = (element: Element) =>
  element.dispatchEvent(new FocusEvent('blur'));

module('react | gestures | press', function (hooks) {
  setupRenderingTest(hooks);

  test('press event listeners fire', async function (assert) {
    const press = spy();
    await render(
      <template><motion.div data-testid="el" @onTap={{press}} /></template>,
    );
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test("press event listeners don't fire if element is disabled", async function (assert) {
    const press = spy();
    await render(
      <template>
        <motion.button data-testid="el" disabled @onTap={{press}} />
      </template>,
    );
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 0);
  });

  test('global press event listeners fire', async function (assert) {
    const press = spy();
    await render(
      <template>
        <div data-testid="target"></div>
        <motion.div @globalTapTarget={{true}} @onTap={{press}} />
      </template>,
    );
    pointerDown(byTestId('target'));
    pointerUp(byTestId('target'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press event listeners fire via keyboard', async function (assert) {
    const press = spy();
    const pressStart = spy();
    const pressCancel = spy();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @onTapStart={{pressStart}}
          @onTap={{press}}
          @onTapCancel={{pressCancel}}
        />
      </template>,
    );
    const el = byTestId('el');
    focusEvent(el);
    keyDown(el, 'Enter');
    await nextFrame();
    assert.strictEqual(pressStart.callCount, 1);

    keyUp(el, 'Enter');
    await nextFrame();
    assert.strictEqual(pressStart.callCount, 1);
    assert.strictEqual(press.callCount, 1);
    assert.strictEqual(pressCancel.callCount, 0);
  });

  test('press cancel event listeners fire via keyboard', async function (assert) {
    const press = spy();
    const pressStart = spy();
    const pressCancel = spy();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @onTapStart={{pressStart}}
          @onTap={{press}}
          @onTapCancel={{pressCancel}}
        />
      </template>,
    );
    const el = byTestId('el');
    focusEvent(el);
    keyDown(el, 'Enter');
    await nextFrame();
    assert.strictEqual(pressStart.callCount, 1);

    blurEvent(el);
    await nextFrame();
    assert.strictEqual(pressStart.callCount, 1);
    assert.strictEqual(press.callCount, 0);
    assert.strictEqual(pressCancel.callCount, 1);
  });

  test('press cancel event listeners not fired via keyboard after keyUp', async function (assert) {
    const press = spy();
    const pressStart = spy();
    const pressCancel = spy();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @onTapStart={{pressStart}}
          @onTap={{press}}
          @onTapCancel={{pressCancel}}
        />
      </template>,
    );
    const el = byTestId('el');
    focusEvent(el);
    keyDown(el, 'Enter');
    keyUp(el, 'Enter');
    await nextFrame();
    assert.strictEqual(pressStart.callCount, 1);

    blurEvent(el);
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
    assert.strictEqual(pressStart.callCount, 1);
    assert.strictEqual(pressCancel.callCount, 0);
  });

  test('press event listeners are cleaned up', async function (assert) {
    const press = spy();
    class State {
      @tracked hasTap = true;
      get onTap() {
        return this.hasTap ? press : undefined;
      }
    }
    const s = new State();
    await render(
      <template><motion.div data-testid="el" @onTap={{s.onTap}} /></template>,
    );
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);

    s.hasTap = false;
    await settled();
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('onTapCancel is correctly removed from a component', async function (assert) {
    const cancelA = spy();
    const noop = () => {};
    await render(
      <template>
        <motion.div data-testid="a" @onTap={{noop}} @onTapCancel={{cancelA}} />
        <motion.div data-testid="b" @onTap={{noop}} />
      </template>,
    );
    const a = byTestId('a');
    const b = byTestId('b');

    pointerDown(a);
    pointerUp(a);
    await nextFrame();
    assert.strictEqual(cancelA.callCount, 0);

    pointerDown(b);
    pointerUp(b);
    await nextFrame();
    assert.strictEqual(cancelA.callCount, 0);
  });

  test('press event listeners fire if triggered by child', async function (assert) {
    const press = spy();
    await render(
      <template>
        <motion.div @onTap={{press}}>
          <motion.div data-testid="child" />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press event listeners fire if triggered by child and released on bound element', async function (assert) {
    const press = spy();
    await render(
      <template>
        <motion.div data-testid="parent" @onTap={{press}}>
          <motion.div data-testid="child" />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('parent'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press event listeners fire if triggered by bound element and released on child', async function (assert) {
    const press = spy();
    await render(
      <template>
        <motion.div data-testid="parent" @onTap={{press}}>
          <motion.div data-testid="child" />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('parent'));
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press cancel fires if press released outside element', async function (assert) {
    const pressCancel = spy();
    await render(
      <template>
        <motion.div data-testid="parent">
          <motion.div @onTapCancel={{pressCancel}} data-testid="child" />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('parent'));
    await nextFrame();
    assert.strictEqual(pressCancel.callCount, 1);
  });

  test("press event listeners doesn't fire if parent is being dragged", async function (assert) {
    const press = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag={{true}}>
            <motion.div data-testid="pressTarget" @onTap={{press}} />
          </motion.div>
        </MotionConfig>
      </template>,
    );
    const pointer = await drag(byTestId('pressTarget')).to(1, 1);
    await pointer.to(10, 10);
    pointer.end();
    await nextFrame();
    assert.strictEqual(press.callCount, 0);
  });

  test('press event listeners do fire if parent is being dragged only a little bit', async function (assert) {
    const press = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag={{true}}>
            <motion.div data-testid="pressTarget" @onTap={{press}} />
          </motion.div>
        </MotionConfig>
      </template>,
    );
    const pointer = await drag(byTestId('pressTarget')).to(0.5, 0.5);
    pointer.end();
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press event listeners do fire after drag gesture on parent element', async function (assert) {
    const press = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag={{true}} data-testid="parent">
            <motion.div @onTap={{press}} data-testid="child" />
          </motion.div>
        </MotionConfig>
      </template>,
    );
    const child = byTestId('child');
    const pointer = await drag(byTestId('parent'), child).to(100, 100);
    pointer.end();
    await nextFrame();

    pointerDown(child);
    pointerUp(child);
    await nextFrame();
    assert.strictEqual(press.callCount, 1);
  });

  test('press event listeners unset', async function (assert) {
    const press = spy();
    class State {
      @tracked renders = 0;
      get onTap() {
        void this.renders;
        return () => press();
      }
    }
    const s = new State();
    await render(
      <template><motion.div data-testid="el" @onTap={{s.onTap}} /></template>,
    );
    s.renders++;
    await settled();

    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));

    s.renders++;
    await settled();
    s.renders++;
    await settled();

    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 3);
  });

  test('press gesture variant applies and unapplies', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    await nextFrame();
    log();
    pointerDown(byTestId('el'));
    await nextFrame();
    log();
    pointerUp(byTestId('el'));
    await nextFrame();
    log();
    assert.deepEqual(history, [0.5, 1, 0.5]);
  });

  test('press gesture variant applies and unapplies via keyboard', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const el = byTestId('el');
    await nextFrame();
    log();
    focusEvent(el);
    keyDown(el, 'Enter');
    await nextFrame();
    log();
    keyUp(el, 'Enter');
    await nextFrame();
    log();
    assert.deepEqual(history, [0.5, 1, 0.5]);
  });

  test('press gesture variant applies and unapplies via blur cancel', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const el = byTestId('el');
    await nextFrame();
    log();
    focusEvent(el);
    keyDown(el, 'Enter');
    await nextFrame();
    log();
    blurEvent(el);
    await nextFrame();
    log();
    assert.deepEqual(history, [0.5, 1, 0.5]);
  });

  test('press gesture variant unapplies children', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div @whileTap="pressed">
          <motion.div
            data-testid="child"
            @variants={{hash pressed=(hash opacity=1)}}
            @style={{hash opacity=opacity}}
            @transition={{hash type=false}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    log();
    pointerDown(byTestId('child'));
    await nextFrame();
    log();
    pointerUp(byTestId('child'));
    await nextFrame();
    log();
    assert.deepEqual(history, [0.5, 1, 0.5]);
  });

  test('press gesture on children returns to parent-defined variant', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div @animate="visible" @initial="hidden">
          <motion.div
            data-testid="child"
            @variants={{hash visible=(hash opacity=1) hidden=(hash opacity=0)}}
            @style={{hash opacity=opacity}}
            @transition={{hash type=false}}
            @whileTap={{hash opacity=0.5}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    log();
    pointerDown(byTestId('child'));
    await nextFrame();
    log();
    pointerUp(byTestId('child'));
    await nextFrame();
    log();
    assert.deepEqual(history, [1, 0.5, 1]);
  });

  test('press gesture works with animation state', async function (assert) {
    let completed = 0;
    let resolveDone: () => void;
    const done = new Promise<void>((resolve) => (resolveDone = resolve));
    // Resolve once both children finish the pressed animation
    const onAnimationComplete = (definition: unknown) => {
      if (definition === 'pressed' && ++completed === 2) resolveDone();
    };
    class State {
      @tracked isPressed = false;
      get animate() {
        return this.isPressed ? ['pressed'] : ['rest'];
      }
      onTapStart = () => (this.isPressed = true);
    }
    const s = new State();
    await render(
      <template>
        <motion.div data-testid="parent" @animate={{s.animate}}>
          <motion.div
            data-testid="a"
            @variants={{hash
              rest=(hash opacity=0.5)
              pressed=(hash opacity=0.8)
            }}
            @transition={{hash duration=0.01}}
            @onAnimationComplete={{onAnimationComplete}}
            @onTapStart={{s.onTapStart}}
          />
          <motion.div
            data-testid="b"
            @variants={{hash
              rest=(hash opacity=0.5)
              pressed=(hash opacity=0.8)
            }}
            @transition={{hash duration=0.01}}
            @onAnimationComplete={{onAnimationComplete}}
          />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('a'));
    await done;
    assert.strictEqual(getComputedStyle(byTestId('a')).opacity, '0.8');
    assert.strictEqual(getComputedStyle(byTestId('b')).opacity, '0.8');
    pointerUp(byTestId('a'));
  });

  test('press gesture variant applies and unapplies with whileHover', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileHover={{hash opacity=0.75}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const el = byTestId('el');
    await nextFrame();
    log(); // 0.5
    pointerEnter(el);
    await nextFrame();
    log(); // 0.75
    pointerDown(el);
    await nextFrame();
    log(); // 1
    pointerUp(el);
    await nextFrame();
    log(); // 0.75
    pointerLeave(el);
    await nextFrame();
    log();
    pointerEnter(el);
    await nextFrame();
    log();
    pointerDown(el);
    await nextFrame();
    log();
    pointerLeave(el);
    await nextFrame();
    log();
    pointerUp(el);
    await nextFrame();
    log();
    assert.deepEqual(history, [0.5, 0.75, 1, 0.75, 0.5, 0.75, 1, 1, 0.5]);
  });

  test('press gesture variant applies and unapplies as state changes', async function (assert) {
    const history: number[] = [];
    const opacity = motionValue(0.5);
    const log = () => history.push(opacity.get());
    class State {
      @tracked isActive = false;
      get rest() {
        return { opacity: this.isActive ? 1 : 0.5 };
      }
      get hover() {
        return { opacity: this.isActive ? 1 : 0.75 };
      }
    }
    const s = new State();
    await render(
      <template>
        <motion.div
          data-testid="el"
          @initial={{s.rest}}
          @animate={{s.rest}}
          @whileHover={{s.hover}}
          @whileTap={{hash opacity=1}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const el = byTestId('el');
    await nextFrame();
    log(); // 0.5
    pointerEnter(el);
    await nextFrame();
    log(); // 0.75
    pointerDown(el);
    await nextFrame();
    log(); // 1
    s.isActive = true;
    await settled();
    pointerUp(el);
    await nextFrame();
    log(); // 1
    pointerLeave(el);
    await nextFrame();
    log(); // 1
    pointerEnter(el);
    await nextFrame();
    log(); // 1
    pointerDown(el);
    await nextFrame();
    log(); // 1
    pointerLeave(el);
    await nextFrame();
    log(); // 1
    pointerUp(el);
    await nextFrame();
    log(); // 1
    assert.deepEqual(history, [0.5, 0.75, 1, 1, 1, 1, 1, 1, 1]);
  });

  test('propagate={{ tap: false }} prevents parent onTap from firing', async function (assert) {
    const parentTap = spy();
    const childTap = spy();
    await render(
      <template>
        <motion.div @onTap={{parentTap}}>
          <motion.div
            data-testid="child"
            @onTap={{childTap}}
            @propagate={{hash tap=false}}
          />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(childTap.callCount, 1);
    assert.strictEqual(parentTap.callCount, 0);
  });

  test('without propagate both parent and child onTap fire', async function (assert) {
    const parentTap = spy();
    const childTap = spy();
    await render(
      <template>
        <motion.div @onTap={{parentTap}}>
          <motion.div data-testid="child" @onTap={{childTap}} />
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(childTap.callCount, 1);
    assert.strictEqual(parentTap.callCount, 1);
  });

  test('propagate={{ tap: false }} isolates whileTap to child only', async function (assert) {
    const parentHistory: number[] = [];
    const childHistory: number[] = [];
    const parentOpacity = motionValue(0.5);
    const childOpacity = motionValue(0.5);
    const log = () => {
      parentHistory.push(parentOpacity.get());
      childHistory.push(childOpacity.get());
    };
    await render(
      <template>
        <motion.div
          @initial={{hash opacity=0.5}}
          @transition={{hash type=false}}
          @whileTap={{hash opacity=1}}
          @style={{hash opacity=parentOpacity}}
        >
          <motion.div
            data-testid="child"
            @initial={{hash opacity=0.5}}
            @transition={{hash type=false}}
            @whileTap={{hash opacity=1}}
            @style={{hash opacity=childOpacity}}
            @propagate={{hash tap=false}}
          />
        </motion.div>
      </template>,
    );
    await nextFrame();
    log();
    pointerDown(byTestId('child'));
    await nextFrame();
    log();
    pointerUp(byTestId('child'));
    await nextFrame();
    log();
    assert.deepEqual(
      { parentHistory, childHistory },
      { parentHistory: [0.5, 0.5, 0.5], childHistory: [0.5, 1, 0.5] },
    );
  });

  test('propagate={{ tap: false }} prevents all ancestor onTap handlers (three levels)', async function (assert) {
    const grandparentTap = spy();
    const parentTap = spy();
    const childTap = spy();
    await render(
      <template>
        <motion.div @onTap={{grandparentTap}}>
          <motion.div @onTap={{parentTap}}>
            <motion.div
              data-testid="child"
              @onTap={{childTap}}
              @propagate={{hash tap=false}}
            />
          </motion.div>
        </motion.div>
      </template>,
    );
    pointerDown(byTestId('child'));
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(childTap.callCount, 1);
    assert.strictEqual(parentTap.callCount, 0);
    assert.strictEqual(grandparentTap.callCount, 0);
  });

  test('ignore press event when button is disabled', async function (assert) {
    const press = spy();
    await render(
      <template>
        <motion.button data-testid="el" @onTap={{press}} disabled />
      </template>,
    );
    pointerDown(byTestId('el'));
    pointerUp(byTestId('el'));
    await nextFrame();
    assert.strictEqual(press.callCount, 0);
  });
});

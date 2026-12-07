/**
 * Ported from motion-v src/features/gestures/focus/__tests__/focus.test.tsx
 * (MIT, Copyright (c) 2024 Rick Huang).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, waitUntil } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { motion, motionValue } from 'ember-motion';
import { nextFrame } from './-utils.ts';

/** Lets a test stub `matches`, as the original does. */
type Matchable = { matches: (selector: string) => boolean };

const anchor = () =>
  document.querySelector('[data-testid="myAnchorElement"]') as HTMLElement;

module('vue | gestures | focus gesture', function (hooks) {
  setupRenderingTest(hooks);

  test('whileFocus not applied when :focus-visible is false', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.a
          data-testid="myAnchorElement"
          href="#"
          @whileFocus={{hash opacity=0.1}}
          @transition={{hash duration=0}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = anchor();
    (element as Matchable).matches = () => false;
    element.focus();
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test('focus applied if focus-visible selector throws unsupported', async function (assert) {
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.a
          data-testid="myAnchorElement"
          href="#"
          @whileFocus={{hash opacity=0.1}}
          @transition={{hash duration=0}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = anchor();
    (element as Matchable).matches = () => {
      throw new Error('this selector not supported');
    };
    element.focus();
    await waitUntil(() => opacity.get() === 0.1, { timeout: 1000 });
    assert.strictEqual(opacity.get(), 0.1);
  });

  test('whileFocus applied as variant', async function (assert) {
    const target = 0.5;
    const variants = { hidden: { opacity: target } };
    const opacity = motionValue(1);
    await render(
      <template>
        <motion.a
          data-testid="myAnchorElement"
          href="#"
          @whileFocus="hidden"
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    const element = anchor();
    (element as Matchable).matches = () => true;
    element.focus();
    // The original waits 15ms; wait for the frame instead of racing it
    await waitUntil(() => opacity.get() === target, { timeout: 1000 }).catch(
      () => {},
    );
    assert.strictEqual(opacity.get(), target);
  });
});

/**
 * Ported from framer-motion src/gestures/__tests__/focus.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { createRef, frame, motion, motionValue } from 'ember-motion';
import { nextFrame } from './-utils.ts';

/** Lets a test stub `matches`, as the original does. */
type Matchable = { matches: (selector: string) => boolean };

const anchor = () =>
  document.querySelector('[data-testid="myAnchorElement"]') as HTMLElement;

module('react | gestures | focus', function (hooks) {
  setupRenderingTest(hooks);

  test('whileFocus applied', async function (assert) {
    const opacity = motionValue(1);
    const ref = createRef<HTMLAnchorElement>();
    await render(
      <template>
        <motion.a
          {{ref}}
          data-testid="myAnchorElement"
          href="#"
          @whileFocus={{hash opacity=0.1}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    (ref.current! as Matchable).matches = () => true;
    anchor().focus();
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.1);
  });

  test('whileFocus not applied when :focus-visible is false', async function (assert) {
    const opacity = motionValue(1);
    const ref = createRef<HTMLAnchorElement>();
    await render(
      <template>
        <motion.a
          {{ref}}
          data-testid="myAnchorElement"
          href="#"
          @whileFocus={{hash opacity=0.1}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    (ref.current! as Matchable).matches = () => false;
    anchor().focus();
    await nextFrame();
    assert.strictEqual(opacity.get(), 1);
  });

  test('whileFocus applied if focus-visible selector throws unsupported', async function (assert) {
    const opacity = motionValue(1);
    const ref = createRef<HTMLAnchorElement>();
    await render(
      <template>
        <motion.a
          {{ref}}
          data-testid="myAnchorElement"
          href="#"
          @whileFocus={{hash opacity=0.1}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    (ref.current! as Matchable).matches = () => {
      throw new Error('this selector not supported');
    };
    anchor().focus();
    await nextFrame();
    assert.strictEqual(opacity.get(), 0.1);
  });

  test('whileFocus applied as variant', async function (assert) {
    const target = 0.5;
    const variants = { hidden: { opacity: target } };
    const opacity = motionValue(1);
    const ref = createRef<HTMLAnchorElement>();
    await render(
      <template>
        <motion.a
          {{ref}}
          data-testid="myAnchorElement"
          href="#"
          @whileFocus="hidden"
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
        />
      </template>,
    );
    (ref.current! as Matchable).matches = () => true;
    anchor().focus();
    await nextFrame();
    assert.strictEqual(opacity.get(), target);
  });

  test('whileFocus is unapplied when blur', async function (assert) {
    const variants = {
      hidden: { opacity: 0.5, transitionEnd: { opacity: 0.75 } },
    };
    const opacity = motionValue(1);
    const ref = createRef<HTMLAnchorElement>();
    let blurred = false;
    let resolveDone: (value: number) => void;
    const done = new Promise<number>((resolve) => (resolveDone = resolve));
    const onComplete = () => {
      frame.postRender(() => blurred && resolveDone(opacity.get()));
    };

    await render(
      <template>
        <motion.a
          {{ref}}
          data-testid="myAnchorElement"
          href="#"
          @whileFocus="hidden"
          @variants={{variants}}
          @transition={{hash type=false}}
          @style={{hash opacity=opacity}}
          @onAnimationComplete={{onComplete}}
        />
      </template>,
    );
    (ref.current! as Matchable).matches = () => true;
    anchor().focus();
    await nextFrame();
    setTimeout(() => {
      blurred = true;
      anchor().blur();
    }, 10);

    assert.strictEqual(await done, 1);
  });
});

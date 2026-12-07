/**
 * Ported from motion-v src/components/__tests__/focus.test.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { Motion } from 'ember-motion';
import { delay } from './-utils.ts';

/** Lets a test stub `matches`, as the original does. */
type Matchable = { matches: (selector: string) => boolean };

/**
 * Programmatic focus doesn't match :focus-visible; keyboard focus would.
 */
function mockFocusVisible(el: Element) {
  const origMatches = el.matches.bind(el);
  (el as Matchable).matches = (selector: string) =>
    selector === ':focus-visible' ? true : origMatches(selector);
}

module('vue | gestures | focus behavior', function (hooks) {
  setupRenderingTest(hooks);

  test('should trigger whileFocus when element receives focus', async function (assert) {
    await render(
      <template>
        <Motion
          data-testid="motion"
          @whileFocus={{hash scale=1.2 boxShadow="0 0 0 2px #ff0088"}}
          @transition={{hash duration=0}}
        />
      </template>,
    );
    const el = document.querySelector('[data-testid="motion"]') as HTMLElement;
    const focused = 'rgb(255, 0, 136) 0px 0px 0px 2px';
    mockFocusVisible(el);
    el.dispatchEvent(new FocusEvent('focus'));
    await delay(50);
    assert.strictEqual(el.style.transform, 'scale(1.2)');
    assert.strictEqual(el.style.boxShadow, focused);
    el.dispatchEvent(new FocusEvent('blur'));
    await delay(50);
    assert.strictEqual(el.style.transform, 'none');
    assert.notStrictEqual(el.style.boxShadow, focused);
  });
});

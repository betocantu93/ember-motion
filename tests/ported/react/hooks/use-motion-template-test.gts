// Ported from framer-motion/src/value/__tests__/use-motion-template.test.tsx (MIT)
//
// React re-runs `useMotionTemplate` with new arguments on re-render. The
// Ember idiom is a `@cached` getter that creates a new template value when
// its arguments change; `<motion.div @style>` accepts the new motion value.
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { cached, tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import {
  motion,
  motionValue,
  useMotionTemplate,
  useMotionValue,
  type MotionValue,
} from 'ember-motion';

module('ported(react) hooks | useMotionTemplate', function (hooks) {
  setupRenderingTest(hooks);

  test('sets initial value', async function (assert) {
    class Demo extends Component {
      x = useMotionValue(1);
      y = useMotionValue(2);
      transform = useMotionTemplate`translateX(${this.x}px) translateY(${this.y}px)`;
      <template>
        <motion.div @style={{hash transform=this.transform}} />
      </template>
    }
    await render(<template><Demo /></template>);
    assert.strictEqual(
      (this.element.firstElementChild as HTMLElement).style.transform,
      'translateX(1px) translateY(2px)',
    );
  });

  test('responds to manual setting from parent value', async function (assert) {
    let x!: MotionValue<number>;
    class Demo extends Component {
      x = (x = useMotionValue(1));
      y = useMotionValue(2);
      transform = useMotionTemplate`translateX(${this.x}px) translateY(${this.y}px)`;
      <template>
        <motion.div @style={{hash transform=this.transform}} />
      </template>
    }
    await render(<template><Demo /></template>);
    // React sets it in an effect, after the first render.
    x.set(10);
    await new Promise((resolve) => requestAnimationFrame(resolve));
    assert.strictEqual(
      (this.element.firstElementChild as HTMLElement).style.transform,
      'translateX(10px) translateY(2px)',
    );
  });

  test('can be re-pointed to another `MotionValue`', async function (assert) {
    const a = motionValue(1);
    const b = motionValue(2);
    class Demo extends Component<{ Args: { value: MotionValue<number> } }> {
      @cached get transform() {
        return useMotionTemplate`translateX(${this.args.value}px)`;
      }
      <template>
        <motion.div @style={{hash transform=this.transform}} />
      </template>
    }
    class State {
      @tracked value = a;
    }
    const state = new State();
    await render(<template><Demo @value={{state.value}} /></template>);
    const element = this.element.firstElementChild as HTMLElement;
    assert.strictEqual(element.style.transform, 'translateX(1px)');

    state.value = b;
    await settled();
    assert.strictEqual(element.style.transform, 'translateX(2px)');
  });

  test('respects static values', async function (assert) {
    class Demo extends Component<{ Args: { y: number } }> {
      x = useMotionValue(1);
      @cached get transform() {
        return useMotionTemplate`translateX(${this.x}px) translateY(${this.args.y}px)`;
      }
      <template>
        <motion.div @style={{hash transform=this.transform}} />
      </template>
    }
    class State {
      @tracked y = 1;
    }
    const state = new State();
    await render(<template><Demo @y={{state.y}} /></template>);
    const element = this.element.firstElementChild as HTMLElement;
    assert.strictEqual(
      element.style.transform,
      'translateX(1px) translateY(1px)',
    );

    state.y = 2;
    await settled();
    assert.strictEqual(
      element.style.transform,
      'translateX(1px) translateY(2px)',
    );
  });
});

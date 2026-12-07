import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import Component from '@glimmer/component';
import {
  useAnimate,
  useTransform,
  useMotionValue,
  MotionText,
  motion,
  createRef,
  useInView,
} from 'ember-motion';

module('hooks smoke', function (hooks) {
  setupRenderingTest(hooks);

  test('useAnimate + MotionText + refs', async function (assert) {
    let comp!: Demo;
    class Demo extends Component {
      [0] = 0;
      animated = useAnimate(this);
      x = useMotionValue(5);
      doubled = useTransform(this.x, (v: number) => v * 2);
      ref = createRef();
      inView = useInView(this, this.ref);
      constructor(o: unknown, a: object) {
        super(o as never, a);
        // eslint-disable-next-line @typescript-eslint/no-this-alias -- exposes the instance to the test
        comp = this;
      }
      get scope() {
        return this.animated[0];
      }
      <template>
        <ul {{this.scope}}><li class="item">a</li></ul>
        <p id="t"><MotionText @value={{this.doubled}} /></p>
        <motion.div id="m" @style={{this.style}} {{this.ref}} />
        <span id="iv">{{if this.inView.isInView "in" "out"}}</span>
      </template>
      get style() {
        return { x: this.x };
      }
    }
    await render(<template><Demo /></template>);
    assert.dom('#t').hasText('10');
    comp.x.set(7);
    await new Promise((r) => requestAnimationFrame(() => r(null)));
    assert.dom('#t').hasText('14');
    await comp.animated[1]('li', { opacity: 0.5 }, { duration: 0.01 });
    assert.strictEqual(
      (document.querySelector('.item') as HTMLElement).style.opacity,
      '0.5',
    );
    await new Promise((r) => setTimeout(r, 100));
    await settled();
    assert.dom('#iv').hasText('in');
    assert.ok(
      document.getElementById('m')!.style.transform.includes('translateX(7px)'),
      document.getElementById('m')!.style.transform,
    );
  });
});

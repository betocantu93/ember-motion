/**
 * Ported from framer-motion
 * packages/framer-motion/src/motion/__tests__/component.test.tsx (MIT).
 *
 * `motion.create("div")` maps to `<Motion @tag="div">`; refs map to
 * `createRef()` used as a modifier.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { trackedObject } from '../../../helpers/tracked-object.ts';
import { createRef, motion, Motion } from 'ember-motion';
import { byTestId, spy, wait } from './-utils.ts';

const transformOf = (element: Element) =>
  (element as HTMLElement).style.transform || 'none';

module(
  'ported(react) | motion | motion component rendering and styles',
  function (hooks) {
    setupRenderingTest(hooks);

    test('renders', async function (assert) {
      await render(<template><motion.div data-testid="el" /></template>);
      assert.dom('[data-testid="el"]').exists();
    });

    test('renders motion div component (using <Motion @tag>) with motion-only args', async function (assert) {
      const onTap = () => {};
      await render(
        <template>
          <Motion @tag="div" id="myCreatedMotionDiv" @onTap={{onTap}} />
        </template>,
      );
      assert.dom('div#myCreatedMotionDiv').exists();
    });

    test('renders HTML and SVG attributes', async function (assert) {
      const ref = createRef<HTMLButtonElement>();
      const stop = (event: Event) => event.stopPropagation();
      await render(
        <template>
          <motion.button title="test" type="button" />
          <motion.button {{ref}} />
          <motion.button
            class="test"
            @animate={{hash rotate=90}}
            @transition={{hash velocity=0}}
            @style={{hash overflow="hidden"}}
            {{on "click" stop}}
          />
          <motion.div
            class="test"
            @animate={{hash rotate=90}}
            @transition={{hash velocity=0}}
            @style={{hash overflow="hidden"}}
            {{on "click" stop}}
          />
          <motion.img src="data:," alt="alternative tag" />
          <motion.a href="https://framer.com" />
          <motion.div role="progressbar" aria-valuemax="100" />
        </template>,
      );
      assert.dom('button[title="test"]').hasAttribute('type', 'button');
      assert.ok(ref.current instanceof HTMLButtonElement);
      assert.dom('img').hasAttribute('alt', 'alternative tag');
      assert.dom('a').hasAttribute('href', 'https://framer.com');
      assert.dom('[role="progressbar"]').hasAttribute('aria-valuemax', '100');
    });

    test('hydrates a provided ref by the time rendering has finished', async function (assert) {
      const vanillaRef = createRef<HTMLDivElement>();
      const motionRef = createRef<HTMLDivElement>();
      await render(
        <template>
          <div {{vanillaRef}}></div>
          <motion.div {{motionRef}} />
        </template>,
      );
      assert.ok(vanillaRef.current);
      assert.ok(motionRef.current);
    });

    test('renders child', async function (assert) {
      await render(
        <template>
          <motion.div><div data-testid="child"></div></motion.div>
        </template>,
      );
      assert.dom('[data-testid="child"]').exists();
    });

    test('renders normal event listeners', async function (assert) {
      const onPointerEnter = spy();
      const onPointerLeave = spy();
      await render(
        <template>
          <motion.div
            data-testid="el"
            {{on "pointerenter" onPointerEnter}}
            {{on "pointerleave" onPointerLeave}}
          />
        </template>,
      );
      const element = byTestId('el');
      element.dispatchEvent(new PointerEvent('pointerenter'));
      element.dispatchEvent(new PointerEvent('pointerleave'));
      assert.strictEqual(onPointerEnter.calls.length, 1);
      assert.strictEqual(onPointerLeave.calls.length, 1);
    });

    test('accepts createRef', async function (assert) {
      const ref = createRef<HTMLButtonElement>();
      await render(
        <template><motion.button type="submit" {{ref}} /></template>,
      );
      assert.strictEqual(ref.current?.getAttribute('type'), 'submit');
    });

    test('generates style attribute if passed a special transform style attr', async function (assert) {
      await render(
        <template>
          <motion.div data-testid="el" @style={{hash x=10 background="#fff"}} />
        </template>,
      );
      const element = byTestId('el');
      assert.strictEqual(element.style.transform, 'translateX(10px)');
      assert.strictEqual(
        getComputedStyle(element).backgroundColor,
        'rgb(255, 255, 255)',
      );
    });

    test('generates style attribute if passed initial', async function (assert) {
      await render(
        <template>
          <motion.div
            data-testid="el"
            @initial={{hash x=10 background="#fff"}}
          />
        </template>,
      );
      const element = byTestId('el');
      assert.strictEqual(element.style.transform, 'translateX(10px)');
      assert.strictEqual(
        getComputedStyle(element).backgroundColor,
        'rgb(255, 255, 255)',
      );
    });

    test('generates style attribute if passed initial as variant label', async function (assert) {
      const variants = { foo: { x: 10, background: '#fff' } };
      await render(
        <template>
          <motion.div data-testid="el" @initial="foo" @variants={{variants}} />
        </template>,
      );
      const element = byTestId('el');
      assert.strictEqual(element.style.transform, 'translateX(10px)');
      assert.strictEqual(
        getComputedStyle(element).backgroundColor,
        'rgb(255, 255, 255)',
      );
    });

    test('generates style attribute if passed initial as false', async function (assert) {
      await render(
        <template>
          <motion.div
            data-testid="el"
            @initial={{false}}
            @animate={{hash x=100}}
          />
        </template>,
      );
      assert.strictEqual(byTestId('el').style.transform, 'translateX(100px)');
    });

    test('generates style attribute if passed initial as variant label is function', async function (assert) {
      const variants = { foo: (i: number) => ({ x: i * 10 }) };
      const childVariants = { foo: (i: number) => ({ x: i * 10 }) };
      await render(
        <template>
          <motion.div @initial="foo" @custom={{0}} @variants={{variants}}>
            <motion.div
              @variants={{childVariants}}
              data-testid="a"
              @custom={{0}}
            />
            <motion.div
              @variants={{childVariants}}
              data-testid="b"
              @custom={{1}}
            />
          </motion.div>
        </template>,
      );
      assert.strictEqual(transformOf(byTestId('a')), 'none');
      assert.strictEqual(transformOf(byTestId('b')), 'translateX(10px)');
    });

    test('generates style attribute for children if passed initial as variant label', async function (assert) {
      const variants = { foo: { x: 10, background: '#fff' } };
      const childVariants = { foo: { opacity: 0, color: '#f00' } };
      await render(
        <template>
          <motion.div @initial="foo" @variants={{variants}}>
            <motion.div @variants={{childVariants}} data-testid="child" />
          </motion.div>
        </template>,
      );
      const style = getComputedStyle(byTestId('child'));
      assert.strictEqual(style.opacity, '0');
      assert.strictEqual(style.color, 'rgb(255, 0, 0)');
    });

    test('generates style attribute for nested children if passed initial as variant label', async function (assert) {
      const variants = { foo: { x: 10, background: '#fff' } };
      const childVariants = { foo: { opacity: 0, color: '#f00' } };
      await render(
        <template>
          <motion.div @initial="foo" @variants={{variants}}>
            <motion.div @variants={{childVariants}} data-testid="child">
              <motion.div
                @variants={{childVariants}}
                data-testid="nestedchild"
              />
            </motion.div>
          </motion.div>
        </template>,
      );
      const style = getComputedStyle(byTestId('nestedchild'));
      assert.strictEqual(style.opacity, '0');
      assert.strictEqual(style.color, 'rgb(255, 0, 0)');
    });

    test('doesnt propagate style for children if passed initial as object', async function (assert) {
      await render(
        <template>
          <motion.ul
            @initial={{hash opacity=0 y=50}}
            @animate={{hash opacity=1 y=0}}
          >
            <motion.li data-testid="child" />
          </motion.ul>
        </template>,
      );
      const child = byTestId('child');
      assert.notStrictEqual(child.style.opacity, '0');
      assert.notStrictEqual(child.style.transform, 'translateY(50px)');
    });

    test('renders styled component and overwrites style', async function (assert) {
      await render(
        <template>
          <motion.div data-testid="el" @style={{hash backgroundColor="#f00"}} />
        </template>,
      );
      assert.strictEqual(
        getComputedStyle(byTestId('el')).backgroundColor,
        'rgb(255, 0, 0)',
      );
    });

    test('renders transform', async function (assert) {
      await render(
        <template>
          <motion.div
            data-testid="el"
            @style={{hash transform="translateX(10px)"}}
          />
        </template>,
      );
      assert.strictEqual(byTestId('el').style.transform, 'translateX(10px)');
    });

    test('filters MotionProps from the DOM', async function (assert) {
      await render(
        <template>
          <motion.div data-testid="el" @initial={{hash opacity=0}} />
        </template>,
      );
      assert.dom('[data-testid="el"]').doesNotHaveAttribute('initial');
    });

    test('layout animations interrupt jump', async function (assert) {
      const p = trackedObject({ open: false });
      const width = () => (p.open ? '200px' : '50px');
      const transition = { layout: { duration: 1, ease: 'linear' } };
      await render(
        <template>
          <motion.div @layout="size">
            <motion.div
              data-testid="box"
              @layout="size"
              @style={{hash width=(width) height="10px"}}
              @transition={{transition}}
            />
          </motion.div>
        </template>,
      );
      p.open = true;
      await settled();
      await wait(500);
      const firstSize = byTestId('box').getBoundingClientRect().width;
      p.open = false;
      await settled();
      const secondSize = byTestId('box').getBoundingClientRect().width;
      // Interrupting the layout animation continues from where it is
      assert.ok(
        Math.abs(firstSize - secondSize) < 50,
        `${firstSize} -> ${secondSize}`,
      );
    });
  },
);

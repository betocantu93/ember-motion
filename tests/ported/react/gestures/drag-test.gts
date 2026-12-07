/**
 * Ported from framer-motion src/gestures/drag/__tests__/index.test.tsx
 * (https://github.com/motiondivision/motion), MIT, Copyright (c) 2018 Framer B.V.
 */
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import {
  AnimatePresence,
  MotionConfig,
  motion,
  motionValue,
} from 'ember-motion';
import {
  MotionValue,
  acceleratedValues,
  transformProps,
  type DragConstraintsFunction,
  type PanInfo,
  type WillChange,
} from 'motion-dom';
import {
  deferred,
  drag,
  dragFrame,
  mockPagePoint,
  nextFrame,
  pointerDown,
  pointerMove,
  pointerUp,
  sleep,
  spy,
  type Point,
} from './-utils.ts';

/** framer-motion's WillChangeMotionValue (useWillChange). */
class WillChangeMotionValue extends MotionValue<string> implements WillChange {
  private isEnabled = false;
  add(name: string) {
    if (transformProps.has(name) || acceleratedValues.has(name)) {
      this.isEnabled = true;
      // eslint-disable-next-line ember/classic-decorator-no-classic-methods -- MotionValue#set, not EmberObject#set
      this.set('transform');
    }
  }
}

const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

module('react | gestures | drag', function (hooks) {
  setupRenderingTest(hooks);

  test('onDragStart fires', async function (assert) {
    const onDragStart = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @onDragStart={{onDragStart}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);
  });

  test('willChange is applied correctly', async function (assert) {
    const willChange = new WillChangeMotionValue('auto');
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="draggable"
            @drag={{true}}
            @dragTransition={{hash bounceStiffness=100000 bounceDamping=100000}}
            @style={{hash willChange=willChange}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('draggable')).to(100, 100);
    await nextFrame();
    assert.strictEqual(willChange.get(), 'transform');
    pointer.end();
  });

  test('willChange is applied correctly when other values are animating', async function (assert) {
    const willChange = new WillChangeMotionValue('auto');
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="draggable"
            @drag="y"
            @dragTransition={{hash bounceStiffness=100000 bounceDamping=100000}}
            @initial={{hash x=0}}
            @animate={{hash x=100}}
            @transition={{hash duration=5}}
            @style={{hash willChange=willChange}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('draggable')).to(100, 100);
    await nextFrame();
    assert.strictEqual(byTestId('draggable').style.willChange, 'transform');
    pointer.end();
    await nextFrame();
    assert.strictEqual(byTestId('draggable').style.willChange, 'transform');
  });

  test("dragStart doesn't fire if dragListener === false", async function (assert) {
    const onDragStart = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @dragListener={{false}}
            @onDragStart={{onDragStart}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 0);
  });

  test('dragEnd fires', async function (assert) {
    const onDragEnd = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @onDragEnd={{onDragEnd}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragEnd.callCount, 1);
  });

  test('disabling drag from onDrag ends the gesture (#2248)', async function (assert) {
    const y = motionValue(0);
    const onDragEnd = spy();
    const onDragTransitionEnd = deferred<void>();

    class State {
      @tracked isEnabled = true;
      get drag() {
        return this.isEnabled && 'y';
      }
      onDrag = (_: PointerEvent, { offset }: PanInfo) => {
        if (offset.y > 100) this.isEnabled = false;
      };
    }
    const s = new State();

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{s.drag}}
            @dragSnapToOrigin={{true}}
            @dragTransition={{hash bounceStiffness=100000 bounceDamping=100000}}
            @style={{hash y=y}}
            @onDrag={{s.onDrag}}
            @onDragEnd={{onDragEnd}}
            @onDragTransitionEnd={{onDragTransitionEnd.resolve}}
          />
        </MotionConfig>
      </template>,
    );

    // Pointer is never released
    const pointer = await drag(byTestId('el')).to(0, 50);
    await pointer.to(0, 150);
    await nextFrame();
    await settled();

    assert.strictEqual(onDragEnd.callCount, 1);

    await onDragTransitionEnd.promise;
    assert.strictEqual(y.get(), 0);

    // Further pointer movement no longer drags the element
    await pointer.to(0, 300);
    assert.strictEqual(y.get(), 0);

    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragEnd.callCount, 1);
  });

  test('dragEnd fires when a child stops pointerup propagation (#2794)', async function (assert) {
    const onDragEnd = spy();
    const stop = (event: Event) => event.stopPropagation();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div data-testid="el" @drag="y" @onDragEnd={{onDragEnd}}>
            <div data-testid="child" {{on "pointerup" stop}}></div>
          </motion.div>
        </MotionConfig>
      </template>,
    );

    await drag(byTestId('el')).to(0, 100);
    pointerUp(byTestId('child'));
    await nextFrame();
    assert.strictEqual(onDragEnd.callCount, 1);
  });

  test('applies a pointermove that arrives in the same frame as pointerup', async function (assert) {
    const x = motionValue(0);
    const onDragEnd = spy<[PointerEvent, PanInfo]>();
    const pos = { x: 0, y: 0 };
    const transformPagePoint = () => pos;
    await render(
      <template>
        <MotionConfig @transformPagePoint={{transformPagePoint}}>
          <motion.div
            data-testid="el"
            @drag="x"
            @dragMomentum={{false}}
            @onDragEnd={{onDragEnd}}
            @style={{hash x=x}}
          />
        </MotionConfig>
      </template>,
    );

    const el = byTestId('el');
    pointerDown(el);
    pos.x = 10;
    pointerMove(document.body);
    await nextFrame();
    assert.strictEqual(x.get(), 10);

    pos.x = 100;
    pointerMove(document.body);
    pointerUp(el);
    await nextFrame();

    assert.strictEqual(x.get(), 100);
    assert.strictEqual(onDragEnd.callCount, 1);
    assert.strictEqual(onDragEnd.calls[0]![1].offset.x, 100);
  });

  test("dragEnd doesn't fire if dragging never initiated", async function (assert) {
    const onDragEnd = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag="x"
            @dragDirectionLock={{true}}
            @onDragEnd={{onDragEnd}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(0, 0);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragEnd.callCount, 0);
  });

  test('dragEnd does fire even if the MotionValues were physically reset', async function (assert) {
    const x = motionValue(0);
    const onDragStart = spy();
    const onDragEnd = spy();
    const onDrag = () => x.set(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag="x"
            @dragDirectionLock={{true}}
            @onDrag={{onDrag}}
            @onDragStart={{onDragStart}}
            @onDragEnd={{onDragEnd}}
            @style={{hash x=x}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(10, 0);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onDragStart.callCount, 1);
    assert.strictEqual(onDragEnd.callCount, 1);
  });

  test("drag handlers aren't frozen at drag session start", async function (assert) {
    let count = 0;
    const onDragEnd = deferred<void>();

    /**
     * Each render passes new handlers that capture that render's
     * `increment`, as the React component's closures do.
     */
    class State {
      @tracked increment = 1;
      get onDragStart() {
        const increment = this.increment;
        return () => {
          count += increment;
          this.increment = 2;
        };
      }
      get onDrag() {
        const increment = this.increment;
        return () => (count += increment);
      }
      get onDragEnd() {
        const increment = this.increment;
        return () => {
          count += increment + 1;
          onDragEnd.resolve();
        };
      }
    }
    const s = new State();

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @onDragStart={{s.onDragStart}}
            @onDrag={{s.onDrag}}
            @onDragEnd={{s.onDragEnd}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 100);
    await dragFrame.postRender();
    await pointer.to(50, 50);
    await dragFrame.postRender();
    pointer.end();
    await onDragEnd.promise;

    assert.true(count >= 11, `count is ${count}`);
  });

  test('dragEnd returns transformed pointer', async function (assert) {
    const onDragEnd = deferred<Point>();
    const p: Point = { x: 0, y: 0 };
    const onDrag = (_e: PointerEvent, { point }: PanInfo) => {
      p.x = point.x;
      p.y = point.y;
    };
    const end = (_e: PointerEvent, { point }: PanInfo) =>
      onDragEnd.resolve(point);

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="draggable"
            @drag={{true}}
            @onDrag={{onDrag}}
            @onDragEnd={{end}}
            @style={{hash x=100 y=100}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('draggable')).to(50, 50);
    pointer.end();
    assert.deepEqual(await onDragEnd.promise, p);
  });

  test('panSessionStart fires', async function (assert) {
    const onPanSessionStart = spy();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @onPanSessionStart={{onPanSessionStart}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 100);
    pointer.end();
    await nextFrame();
    assert.strictEqual(onPanSessionStart.callCount, 1);
  });

  test('dragTransitionEnd fires', async function (assert) {
    const onDragTransitionEnd = deferred<boolean>();
    const done = () => onDragTransitionEnd.resolve(true);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @onDragTransitionEnd={{done}}
            @dragConstraints={{hash top=0 left=0 right=0 bottom=0}}
            @dragTransition={{hash bounceStiffness=100000 bounceDamping=100000}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(1, 1);
    await pointer.to(50, 50);
    pointer.end();
    assert.true(await onDragTransitionEnd.promise);
  });

  test('drag momentum is applied', async function (assert) {
    const x = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div data-testid="el" @drag="x" @style={{hash x=x}} />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(1, 1);
    await pointer.to(50, 50);
    pointer.end();
    await nextFrame();
    await nextFrame();
    assert.true(x.get() > 50, `x is ${x.get()}`);
  });

  test('limit to initial direction: x', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @dragDirectionLock={{true}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(100, 0);
    await pointer.to(50, 4);
    await pointer.to(200, 10);
    pointer.end();
    assert.deepEqual({ x: x.get(), y: y.get() }, { x: 200, y: 0 });
  });

  test('limit to initial direction: y', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag="y"
            @dragDirectionLock={{true}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(0, 100);
    await pointer.to(4, 50);
    await pointer.to(10, 200);
    pointer.end();
    assert.deepEqual({ x: x.get(), y: y.get() }, { x: 0, y: 200 });
  });

  test('block drag propagation', async function (assert) {
    const childX = motionValue(0);
    const parentX = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag="x" @style={{hash x=parentX}}>
            <motion.div
              data-testid="child"
              @drag={{true}}
              @style={{hash x=childX}}
            />
          </motion.div>
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('child')).to(10, 0);
    await pointer.to(20, 0);
    pointer.end();
    assert.deepEqual(
      { parentX: parentX.get(), childX: childX.get() },
      { parentX: 0, childX: 20 },
    );
  });

  test('block drag propagation release velocity', async function (assert) {
    const childX = motionValue(0);
    const parentX = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag="x" @style={{hash x=parentX}}>
            <motion.div
              data-testid="child"
              @drag={{true}}
              @style={{hash x=childX}}
            />
          </motion.div>
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('child')).to(10, 0);
    await pointer.to(20, 0);
    pointer.end();
    assert.strictEqual(parentX.get(), 0);
  });

  test('block drag propagation even after parent has been dragged', async function (assert) {
    const childX = motionValue(0);
    const parentX = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div data-testid="parent" @drag="x" @style={{hash x=parentX}}>
            <motion.div
              data-testid="child"
              @drag={{true}}
              @style={{hash x=childX}}
            />
          </motion.div>
        </MotionConfig>
      </template>,
    );

    let pointer = await drag(byTestId('parent')).to(10, 0);
    await pointer.to(20, 0);
    pointer.end();

    pointer = await drag(byTestId('child')).to(10, 0);
    await pointer.to(20, 0);
    pointer.end();

    assert.true(
      Math.abs(parentX.get() - 20) < 0.01,
      `parentX ${parentX.get()}`,
    );
    assert.true(Math.abs(childX.get() - 20) < 0.01, `childX ${childX.get()}`);
  });

  test('whileDrag applies animation state', async function (assert) {
    const opacity = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @whileDrag={{hash opacity=0.5}}
            @transition={{hash type=false}}
            @style={{hash opacity=opacity}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(0, 100);
    await pointer.to(4, 50);
    assert.strictEqual(opacity.get(), 0.5);
    await pointer.to(10, 200);
    pointer.end();
    await nextFrame();
    assert.strictEqual(opacity.get(), 0);
  });

  test('enable drag propagation', async function (assert) {
    const childX = motionValue(0);
    const parentX = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag="x" @style={{hash x=parentX}}>
            <motion.div
              data-testid="child"
              @drag="x"
              @dragPropagation={{true}}
              @style={{hash x=childX}}
            />
          </motion.div>
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('child')).to(10, 0);
    await pointer.to(20, 0);
    pointer.end();
    assert.deepEqual(
      { parentX: parentX.get(), childX: childX.get() },
      { parentX: 20, childX: 20 },
    );
  });

  test('allow drag propagation on opposing axis', async function (assert) {
    const parentX = motionValue(0);
    const parentY = motionValue(0);
    const childX = motionValue(0);
    const childY = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div @drag="x" @style={{hash x=parentX y=parentY}}>
            <motion.div
              data-testid="child"
              @drag="y"
              @style={{hash x=childX y=childY}}
            />
          </motion.div>
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('child')).to(10, 10);
    await pointer.to(20, 20);
    pointer.end();
    assert.deepEqual(
      {
        parentX: parentX.get(),
        parentY: parentY.get(),
        childX: childX.get(),
        childY: childY.get(),
      },
      { parentX: 20, parentY: 0, childX: 0, childY: 20 },
    );
  });

  for (const [name, constraints, to, expected] of [
    ['left', { left: -100 }, [-200, 50], { x: -100, y: 50 }],
    ['right', { right: 300 }, [500, 50], { x: 300, y: 50 }],
    ['top', { top: -100 }, [500, -500], { x: 500, y: -100 }],
    ['bottom', { bottom: 100 }, [500, 500], { x: 500, y: 100 }],
  ] as const) {
    test(`impose ${name} drag constraint`, async function (assert) {
      const x = motionValue(0);
      const y = motionValue(0);
      await render(
        <template>
          <MotionConfig @transformPagePoint={{mockPagePoint}}>
            <motion.div
              data-testid="el"
              @drag={{true}}
              @dragConstraints={{constraints}}
              @dragElastic={{false}}
              @style={{hash x=x y=y}}
            />
          </MotionConfig>
        </template>,
      );

      const pointer = await drag(byTestId('el')).to(1, 1);
      await pointer.to(to[0], to[1]);
      pointer.end();
      assert.deepEqual({ x: x.get(), y: y.get() }, expected);
    });
  }

  test('a dragConstraints function moves the element itself, across re-renders', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    const started = spy();

    // Holds the element on the line y = x. A new function each render
    class State {
      @tracked renders = 0;
      get diagonal(): DragConstraintsFunction {
        void this.renders;
        return ((context: any) => {
          started();
          const point = {
            ...context.originPoint,
            move() {
              const along = (point.x + point.y) / 2;
              context.getAxisMotionValue('x').set(along);
              context.getAxisMotionValue('y').set(along);
            },
            release: () => Promise.resolve(),
          };
          return point;
        }) as DragConstraintsFunction;
      }
    }
    const s = new State();

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @dragConstraints={{s.diagonal}}
            @dragMomentum={{false}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(10, 0);
    s.renders++;
    await settled();
    await pointer.to(30, 10);
    pointer.end();

    assert.strictEqual(started.callCount, 1);
    assert.deepEqual({ x: x.get(), y: y.get() }, { x: 20, y: 20 });
  });

  test('drag constraints can be updated', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    class State {
      @tracked constraints = { top: -100, bottom: 0 };
    }
    const s = new State();

    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @drag={{true}}
            @dragConstraints={{s.constraints}}
            @dragElastic={{false}}
            @style={{hash x=x y=y}}
          />
        </MotionConfig>
      </template>,
    );
    s.constraints = { top: -100, bottom: 0 };
    await settled();
    s.constraints = { top: -50, bottom: 0 };
    await settled();
    s.constraints = { top: -50, bottom: 0 };
    await settled();

    const pointer = await drag(byTestId('el')).to(1, 1);
    await pointer.to(500, -500);
    pointer.end();
    assert.deepEqual({ x: x.get(), y: y.get() }, { x: 500, y: -50 });
  });

  test('applies drag transition', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="el"
            @style={{hash x=x y=y}}
            @drag="x"
            @dragConstraints={{hash left=-500 right=500}}
            @dragElastic={{true}}
            @dragMomentum={{false}}
            @dragTransition={{hash
              bounceStiffness=300000
              bounceDamping=1000000
            }}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(1, 1);
    await pointer.to(-500, 0);
    pointer.end();
    await sleep(50);
    assert.true(Math.abs(x.get() + 500) < 0.01, `x is ${x.get()}`);
  });

  test('pointer down kills momentum', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div data-testid="el" @style={{hash x=x y=y}} @drag={{true}} />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('el')).to(1, 1);
    await pointer.to(100, 100);
    pointer.end();

    const lastX = x.get();
    pointerDown(byTestId('el'));
    await sleep(20);
    assert.strictEqual(x.get(), lastX);
    pointerUp(byTestId('el'));
  });

  test('cleans up pan session event listeners when unmounting during active gesture', async function (assert) {
    const x = motionValue(0);
    const y = motionValue(0);
    class State {
      @tracked show = true;
    }
    const s = new State();
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          {{#if s.show}}
            <motion.div
              data-testid="draggable"
              @drag={{true}}
              @style={{hash x=x y=y}}
            />
          {{/if}}
        </MotionConfig>
      </template>,
    );

    pointerDown(byTestId('draggable'));
    await nextFrame();
    const xBefore = x.get();

    // Unmount while gesture is active
    s.show = false;
    await settled();
    await nextFrame();

    pointerMove(document.body);
    await nextFrame();
    assert.strictEqual(x.get(), xBefore);
    pointerUp(document.body);
  });

  test('drag starts from the resolved value of a CSS variable (#2390)', async function (assert) {
    const y = motionValue('var(--y)');
    const style = { y, '--y': '80px' };
    await render(
      <template>
        <MotionConfig @transformPagePoint={{mockPagePoint}}>
          <motion.div
            data-testid="draggable"
            @drag="y"
            @dragMomentum={{false}}
            @style={{style}}
          />
        </MotionConfig>
      </template>,
    );

    const pointer = await drag(byTestId('draggable')).to(0, 10);

    // Dragging down 10px should continue from --y (80px), not
    // concatenate onto the "var(--y)" string.
    // eslint-disable-next-line @typescript-eslint/no-unnecessary-type-assertion -- needed by Glint: y is a MotionValue<string> that now holds a number
    assert.strictEqual(y.get() as unknown, 90);
    assert.strictEqual(
      byTestId('draggable').style.transform,
      'translateY(90px)',
    );
    pointer.end();
  });
});

module(
  'react | gestures | drag | keyboard accessible elements',
  function (hooks) {
    setupRenderingTest(hooks);

    test('drag gesture starts on a motion.button with drag prop', async function (assert) {
      const onDragStart = spy();
      const x = motionValue(0);
      await render(
        <template>
          <MotionConfig @transformPagePoint={{mockPagePoint}}>
            <motion.button
              data-testid="draggable-button"
              @drag={{true}}
              @onDragStart={{onDragStart}}
              @style={{hash x=x}}
            />
          </MotionConfig>
        </template>,
      );

      const pointer = await drag(byTestId('draggable-button')).to(100, 100);
      pointer.end();
      await nextFrame();
      assert.strictEqual(onDragStart.callCount, 1);
      assert.true(x.get() >= 100);
    });

    test('drag gesture starts on a motion.input with drag prop', async function (assert) {
      const onDragStart = spy();
      const x = motionValue(0);
      await render(
        <template>
          <MotionConfig @transformPagePoint={{mockPagePoint}}>
            <motion.input
              data-testid="draggable-input"
              @drag={{true}}
              @onDragStart={{onDragStart}}
              @style={{hash x=x}}
            />
          </MotionConfig>
        </template>,
      );

      const pointer = await drag(byTestId('draggable-input')).to(100, 100);
      pointer.end();
      await nextFrame();
      assert.strictEqual(onDragStart.callCount, 1);
      assert.true(x.get() >= 100);
    });

    test('drag gesture starts on a motion.a with drag prop', async function (assert) {
      const onDragStart = spy();
      const x = motionValue(0);
      await render(
        <template>
          <MotionConfig @transformPagePoint={{mockPagePoint}}>
            <motion.a
              data-testid="draggable-link"
              href="#"
              @drag={{true}}
              @onDragStart={{onDragStart}}
              @style={{hash x=x}}
            />
          </MotionConfig>
        </template>,
      );

      const pointer = await drag(byTestId('draggable-link')).to(100, 100);
      pointer.end();
      await nextFrame();
      assert.strictEqual(onDragStart.callCount, 1);
      assert.true(x.get() >= 100);
    });

    for (const [name, starts] of [
      ['input', false],
      ['textarea', false],
      ['select', false],
      ['button', true],
      ['link', true],
    ] as const) {
      test(`drag gesture ${starts ? 'starts' : 'does not start'} when clicking a child ${name}`, async function (assert) {
        const onDragStart = spy();
        const x = motionValue(0);
        await render(
          <template>
            <MotionConfig @transformPagePoint={{mockPagePoint}}>
              <motion.div
                data-testid="draggable"
                @drag={{true}}
                @onDragStart={{onDragStart}}
                @style={{hash x=x}}
              >
                {{#if (eq name "input")}}
                  <input data-testid="child" aria-label="Child" />
                {{else if (eq name "textarea")}}
                  <textarea data-testid="child" aria-label="Child"></textarea>
                {{else if (eq name "select")}}
                  <select data-testid="child" aria-label="Child"><option>Option
                      1</option></select>
                {{else if (eq name "button")}}
                  <button type="button" data-testid="child">Click me</button>
                {{else}}
                  <a data-testid="child" href="#">Click me</a>
                {{/if}}
              </motion.div>
            </MotionConfig>
          </template>,
        );

        const pointer = await drag(byTestId('draggable'), byTestId('child')).to(
          100,
          100,
        );
        pointer.end();
        await nextFrame();

        if (starts) {
          assert.strictEqual(onDragStart.callCount, 1);
          assert.true(x.get() >= 100);
        } else {
          assert.strictEqual(onDragStart.callCount, 0);
          assert.strictEqual(x.get(), 0);
        }
      });
    }
  },
);

module(
  'react | gestures | drag | AnimatePresence initial={false}',
  function (hooks) {
    setupRenderingTest(hooks);

    test('drag starts from animate value, not initial value', async function (assert) {
      await render(
        <template>
          <AnimatePresence @initial={{false}}>
            <MotionConfig @transformPagePoint={{mockPagePoint}}>
              <motion.div
                data-testid="draggable"
                @drag="y"
                @dragMomentum={{false}}
                @initial={{hash y=200}}
                @animate={{hash y=0}}
              />
            </MotionConfig>
          </AnimatePresence>
        </template>,
      );

      const pointer = await drag(byTestId('draggable')).to(0, 10);
      assert.strictEqual(
        byTestId('draggable').style.transform,
        'translateY(10px)',
      );
      pointer.end();
    });
  },
);

function eq(a: unknown, b: unknown) {
  return a === b;
}

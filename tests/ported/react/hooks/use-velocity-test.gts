// Ported from framer-motion/src/value/__tests__/use-velocity.test.tsx (MIT)
import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render } from '@ember/test-helpers';
import Component from '@glimmer/component';
import { frame, frameData, frameSteps, time } from 'motion-dom';
import { mirrorEasing, MotionGlobalConfig } from 'motion-utils';
import {
  animate,
  useMotionValue,
  useMotionValueEvent,
  useVelocity,
} from 'ember-motion';

const setFrameData = (interval: number, newTime: number) => {
  time.set(newTime);
  frameData.timestamp = newTime;
  frameData.delta = interval;
};

const syncDriver =
  (interval = 10) =>
  (update: (v: number) => void) => {
    let isRunning = true;
    let elapsed = 0;

    return {
      start: () => {
        setTimeout(() => {
          update(elapsed);
          while (isRunning) {
            elapsed += interval;
            setFrameData(interval, elapsed);
            update(elapsed);
            frameSteps.update.process(frameData);
          }
        }, 0);
      },
      stop: () => (isRunning = false),
      now: () => elapsed,
    };
  };

module('ported(react) hooks | useVelocity', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    MotionGlobalConfig.useManualTiming = true;
    /**
     * With manual timing, Motion's clock reads the frame timestamp. Jest
     * starts it near 0; here real frames have already run, so start it at
     * 0 to keep the animation's timeline the same as the original test.
     */
    frameData.timestamp = 0;
  });
  hooks.afterEach(function () {
    MotionGlobalConfig.useManualTiming = false;
    frameData.isProcessing = false;
  });

  test('creates a motion value that updates with the velocity of the provided motion value', async function (assert) {
    const output: number[] = [];
    const outputVelocity: number[] = [];
    const outputAcceleration: number[] = [];

    const done = new Promise<void>((resolve) => {
      class Demo extends Component {
        constructor(owner: unknown, args: object) {
          super(owner as never, args);
          time.set(0);

          const x = useMotionValue(0, this);
          const xVelocity = useVelocity(x, this);
          const xAcceleration = useVelocity(xVelocity, this);

          useMotionValueEvent(this, x, 'change', (v: number) =>
            output.push(Math.round(v)),
          );
          useMotionValueEvent(this, xVelocity, 'change', (v: number) =>
            outputVelocity.push(Math.round(v)),
          );
          useMotionValueEvent(this, xAcceleration, 'change', (v: number) =>
            outputAcceleration.push(Math.round(v)),
          );

          animate(x, 1000, {
            duration: 0.1,
            ease: mirrorEasing((v: number) => v * v),
            driver: syncDriver(),
            onComplete: () => {
              /**
               * Wait a few frames to allow the derived values to "settle",
               * as when a motion value is set it sets a velocity check for
               * the end of the following frame. The more derivatives, the
               * more frames it takes for all values to settle.
               */
              frameData.timestamp = 110;
              frameSteps.update.process(frameData);
              frame.postRender(() => {
                frameData.timestamp = 120;
                frameSteps.update.process(frameData);
                frame.postRender(() => {
                  frameData.timestamp = 130;
                  frameSteps.update.process(frameData);
                  frame.postRender(() => {
                    frameData.timestamp = 140;
                    frameSteps.update.process(frameData);
                    frame.postRender(() => {
                      frameData.timestamp = 150;
                      frameSteps.update.process(frameData);
                      resolve();
                    });
                  });
                });
              });
            },
          } as never);
        }
      }
      void render(<template><Demo /></template>);
    });

    await done;
    assert.deepEqual(output, [20, 80, 180, 320, 500, 680, 820, 920, 980, 1000]);
    assert.deepEqual(
      outputVelocity,
      [2000, 6000, 10000, 14000, 18000, 18000, 14000, 10000, 6000, 2000, 0],
    );
    assert.deepEqual(outputAcceleration.slice(0, 3), [200000, 400000, 400000]);
  });
});

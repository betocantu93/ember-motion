import { frame } from 'motion';
import { waitUntil } from '@ember/test-helpers';

/** Resolves after Motion's next frame has rendered. */
export const nextFrame = () =>
  new Promise<void>((resolve) => frame.postRender(() => resolve()));

export async function frames(count: number) {
  for (let i = 0; i < count; i++) await nextFrame();
}

export const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Poll until `condition` holds (fails the test on timeout). */
export const until = (condition: () => unknown, timeout = 3000) =>
  waitUntil(() => Boolean(condition()), {
    timeout,
    timeoutMessage: `timed out waiting for ${String(condition)}`,
  });

/** The element with id `c`, which tests use as their container. */
export const container = () => document.getElementById('c')!;

export const byTestId = (id: string | number) =>
  document.querySelector<HTMLElement>(`[data-testid="${id}"]`);

/**
 * ember-qunit scales #ember-testing to 50%. Projection, like framer-motion,
 * doesn't correct for transformed ancestors that aren't motion elements, so
 * tests that check layout animations on screen render at full size.
 */
export function setupUnscaledContainer(hooks: NestedHooks) {
  const className = 'ember-testing-container-full-screen';
  hooks.beforeEach(() => {
    document
      .getElementById('ember-testing-container')
      ?.classList.add(className);
  });
  hooks.afterEach(() => {
    document
      .getElementById('ember-testing-container')
      ?.classList.remove(className);
  });
}

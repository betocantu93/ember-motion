import { TrackedObject } from 'tracked-built-ins';

/**
 * `trackedObject` from `@ember/reactive/collections`, which only newer Ember has: the tests run on every Ember the
 * try scenarios cover.
 */
export const trackedObject = <T extends Record<PropertyKey, unknown>>(
  value: T,
): T => new TrackedObject(value);

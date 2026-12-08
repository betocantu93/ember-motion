import type { ComponentLike, ModifierLike } from '@glint/template';
import Motion, { type MotionSignature } from '../components/motion.gts';
import { asMotionModifier } from './modifier.ts';
import type { MotionModifierSignature } from './motion-modifier.ts';

type HTMLTags = HTMLElementTagNameMap;
type SVGTags = Omit<SVGElementTagNameMap, keyof HTMLTags>;

export type MotionComponents = {
  [K in keyof HTMLTags]: ComponentLike<
    Omit<MotionSignature<HTMLTags[K]>, 'Args'> & {
      Element: HTMLTags[K];
      Args: Omit<MotionSignature['Args'], 'tag'>;
    }
  >;
} & {
  [K in keyof SVGTags]: ComponentLike<
    Omit<MotionSignature<SVGTags[K]>, 'Args'> & {
      Element: SVGTags[K];
      Args: Omit<MotionSignature['Args'], 'tag'>;
    }
  >;
};

export type MotionNamespace = MotionComponents &
  ModifierLike<MotionModifierSignature>;

const cache = new Map<string, unknown>();

const notTags = new Set([
  'then',
  'toJSON',
  'constructor',
  'valueOf',
  'toString',
  'prototype',
]);
const isTagName = (key: string) =>
  /^[a-zA-Z][a-zA-Z0-9-]*$/.test(key) && !notTags.has(key);

function componentFor(tag: string) {
  let component = cache.get(tag);
  if (!component) {
    component = class extends Motion {
      get tag() {
        return tag;
      }
    };
    Object.defineProperty(component, 'name', { value: `motion.${tag}` });
    cache.set(tag, component);
  }
  return component;
}

/**
 * `motion` is both a namespace of components and a modifier:
 *
 * ```gjs
 * <motion.div @animate={{hash x=100}} />
 * <div {{motion animate=(hash x=100)}}></div>
 * ```
 */
export const motion = asMotionModifier(
  new Proxy(
    {},
    {
      get(target, key) {
        if (typeof key !== 'string' || !isTagName(key)) {
          return Reflect.get(target, key) as unknown;
        }
        return componentFor(key);
      },
    },
  ),
) as unknown as MotionNamespace;

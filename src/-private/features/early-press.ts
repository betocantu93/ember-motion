/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import { isPrimaryPointer } from 'motion-dom';

/**
 * A press made while drag's code was on its way, for as long as it's held.
 * An element that becomes draggable when the code arrives starts dragging
 * from it, as it would have had the code been there.
 */
export let earlyPress: PointerEvent | undefined;

const press = (event: PointerEvent) => {
  earlyPress = isPrimaryPointer(event) ? event : undefined;
};

const release = () => {
  earlyPress = undefined;
};

const events = {
  pointerdown: press,
  pointerup: release,
  pointercancel: release,
};

const listen = (method: 'addEventListener' | 'removeEventListener') => {
  for (const [name, handler] of Object.entries(events)) {
    window[method](name, handler as EventListener, true);
  }
};

/**
 * Keep the latest press until the returned function is called.
 */
export function watchEarlyPresses() {
  if (typeof window === 'undefined') return release;

  listen('addEventListener');

  return () => {
    listen('removeEventListener');
    release();
  };
}

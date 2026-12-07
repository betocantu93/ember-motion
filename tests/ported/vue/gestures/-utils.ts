/**
 * Pointer and frame helpers for the motion-v gesture suites.
 * Ported from motion-v src/features/gestures/__tests__/utils.ts
 * (MIT, Copyright (c) 2024 Rick Huang).
 *
 * The original stubs PointerEvent with a MouseEvent subclass for happy-dom;
 * here they're real PointerEvents in Chrome.
 */
import { settled } from '@ember/test-helpers';
import { frame } from 'motion-dom';

function pointer(type: string, x: number, y: number, buttons: number) {
  return new PointerEvent(type, {
    bubbles: true,
    cancelable: true,
    composed: true,
    isPrimary: true,
    pointerId: 1,
    pointerType: 'mouse',
    clientX: x,
    clientY: y,
    button: 0,
    buttons,
  });
}

export function pointerDown(el: Element, x = 0, y = 0) {
  el.dispatchEvent(pointer('pointerdown', x, y, 1));
}

export function pointerMove(x: number, y: number) {
  window.dispatchEvent(pointer('pointermove', x, y, 1));
}

/** Dispatched on the window: the normal end of a gesture. */
export function pointerUp(x: number, y: number) {
  window.dispatchEvent(pointer('pointerup', x, y, 0));
}

/** Dispatched on an element so a descendant handler can stopPropagation() it. */
export function pointerUpOn(el: Element, x: number, y: number) {
  el.dispatchEvent(pointer('pointerup', x, y, 0));
}

/** Waits for Motion's next frame to render, then for Ember to settle. */
export async function nextFrame() {
  await new Promise<void>((resolve) => frame.postRender(() => resolve()));
  await settled();
}

export async function nextFrames(n = 2) {
  for (let i = 0; i < n; i++) await nextFrame();
}

export const delay = (ms: number) =>
  new Promise((resolve) => setTimeout(resolve, ms));

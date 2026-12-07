/**
 * Ported from framer-motion (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */
import {
  addPointerEvent,
  Feature,
  frame,
  PanSession,
  type PanInfo,
} from 'motion-dom';
import type { TransformPoint } from 'motion-utils';

type PanEventHandler = (event: PointerEvent, info: PanInfo) => void;
type PanHandlerProps = {
  onPanSessionStart?: PanEventHandler;
  onPanStart?: PanEventHandler;
  onPan?: PanEventHandler;
  onPanEnd?: PanEventHandler;
};
const asyncHandler =
  (handler?: PanEventHandler) => (event: PointerEvent, info: PanInfo) => {
    if (handler) {
      frame.update(() => handler(event, info), false, true);
    }
  };

export class PanGesture extends Feature<Element> {
  private session?: PanSession;

  private removePointerDownListener!: VoidFunction;

  onPointerDown(pointerDownEvent: PointerEvent) {
    this.session = new PanSession(
      pointerDownEvent,
      this.createPanHandlers() as never,
      {
        transformPagePoint: this.node.getTransformPagePoint() as
          TransformPoint | undefined,
        // Fixes https://github.com/motiondivision/motion/issues/2270
        contextWindow: this.node.current?.ownerDocument.defaultView,
      },
    );
  }

  createPanHandlers() {
    // Handlers are props callbacks, called without a `this`.
    const { onPanSessionStart, onPanStart, onPan, onPanEnd } =
      this.node.getProps() as PanHandlerProps;

    return {
      onSessionStart: asyncHandler(onPanSessionStart),
      onStart: asyncHandler(onPanStart),
      onMove: asyncHandler(onPan),
      onEnd: (event: PointerEvent, info: PanInfo) => {
        delete this.session;
        if (onPanEnd) {
          frame.postRender(() => onPanEnd(event, info));
        }
      },
    };
  }

  mount() {
    this.removePointerDownListener = addPointerEvent(
      this.node.current!,
      'pointerdown',
      (event: PointerEvent) => this.onPointerDown(event),
    );
  }

  update() {
    this.session?.updateHandlers(this.createPanHandlers() as never);
  }

  unmount() {
    this.removePointerDownListener();
    this.session?.end();
  }
}

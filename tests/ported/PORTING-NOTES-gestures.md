# Porting notes: gestures, drag and Reorder

Ported suites live in `tests/ported/react/gestures/` (framer-motion) and
`tests/ported/vue/gestures/` (motion-v).

## Skipped tests

framer-motion:

- `render/dom/__tests__/features-drag.test.tsx`: "uses lightweight measurement
  node", "unmounts and remounts measurement node", "upgrades to
  HTMLProjectionNode". These test LazyMotion's `domDrag` feature bundle loading
  its projection node lazily. Ember Motion has no feature bundles or `m`.
- `gestures/drag/__tests__/index.test.tsx`: "outputs to external values if
  provided", "drag momentum is applied to external values", "updates position
  when updating drag constraints" and "accepts new motion values". They're
  `test.skip` (the last two marked TODO) upstream.
- `components/Reorder/__tests__/lazy-motion.test.tsx`: LazyMotion feature
  loading.
- `components/Reorder/__tests__/server.ssr.test.tsx`: React server rendering
  strings.
- `components/Reorder/__tests__/strict-warning.test.tsx`: React StrictMode.
- `components/Reorder/__tests__/tree-shaking.test.ts`: checks framer-motion's
  bundle entry points.
- `components/Reorder/__tests__/board.test.tsx`: Reorder Board isn't
  implemented (out of scope for this pass).
- `gestures/__tests__/pinch.test.tsx`: out of scope for this pass.
- `gestures/__tests__/step-frames.test.tsx` and `is-node-or-child.test.tsx`:
  weren't in this area's list. They test a jest helper and a framer-motion
  internal.

motion-v: nothing was skipped. "adds tabindex=0 when whilePress is set" is
`it.skip` upstream because happy-dom has no `offsetHeight`. It runs here.

## Adaptations

- **Real layout.** The jsdom/happy-dom suites stub `getBoundingClientRect`,
  or register layouts with the Reorder context by hand. Here the elements are
  laid out with the same sizes, using `position: fixed` boxes and CSS grids.
  ember-qunit docks `#ember-testing` at half scale in a corner, so
  layout-reading tests use `setupFullScreenContainer` (scale 1, at the
  viewport's top left).
- **Pointer events.** Pointer events are real `PointerEvent`s.
  framer-motion's `MockDrag` sets points through `transformPagePoint`, and the
  drag and pan tests keep it. The Reorder drags send real `clientX`/`clientY`
  instead: `transformPagePoint` also maps the items' measured layout boxes,
  which would collapse them onto one point. A pan's first move has no
  velocity yet, and Reorder goes by velocity, so those drags wait a tick
  after the press and move twice.
- **Settling Ember renders.** `press()` and the drag helpers await Ember's
  `settled()`, as the originals' `act()` waits for React.
- **Manual frames.** `press-options` uses `MotionGlobalConfig.useManualTiming`
  and `processFrame` (`stepFrames`) in place of jest fake timers.
- **Ref cleanup.** framer's "Calls a ref callback's cleanup" checks the
  callback ref's cleanup. Here the same thing is checked through a modifier's
  teardown.
- **Reading the Reorder context.** Tests that read the group's context find
  it through the DOM (`findBlock(node, 'reorder')`), the way items do.
- **Union-typed values.** "Accepts union array types for values prop" is a
  type test. `ReorderGroup` is generic over the values' array type, so
  `number[] | string[]` typechecks. The template iterates a
  `(number | string)[]` getter because Glint's `#each` can't take a union of
  array types.
- **motion-v drag-sync constraints.**
  - "re-reads root scroll before measuring ref constraints": this motion-dom
    measures ref constraints with the layout (on mount and on layout
    changes), not at drag start. The test stubs the document's `scrollTop`
    after mount and calls `resolveRefConstraints()` directly.
  - "remeasures ref constraints when a layoutScroll ancestor scrolls":
    scrolling for real moves the container along with the box, so the
    expected travel is the unscrolled `[-10, 140]`. With the original's
    frozen rects it would be `[70, 220]`.
- **motion-v pan-session.** "settles window scroll" stubs `window.scrollY`,
  as the original does, and restores the descriptor afterwards.
- **motion-v focus.** "whileFocus applied as variant" waits for the value
  instead of a fixed 15ms.
- **motion-v #276.** The test reads opacity from `getComputedStyle`. Chrome
  runs opacity as a native (WAAPI) animation, which doesn't update the inline
  style partway through.
- **Focus after DOM moves.** Glimmer doesn't restore focus after it moves a
  keyed element. `Reorder.Group` refocuses the moved item, and the item
  ignores the blur this causes, so keyboard reordering keeps focus and the
  grab, as React does.

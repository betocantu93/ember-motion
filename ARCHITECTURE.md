# ember-motion architecture

ember-motion is an Ember port of [Motion](https://motion.dev) built the same
way as Motion for Vue: Motion's framework-agnostic engine (`motion-dom`) does
the animating, and ember-motion supplies the framework lifecycle.

## Public API (`src/index.ts`)

- Everything from the vanilla `motion` package (`animate`, `scroll`,
  `inView`, `stagger`, `spring`, `motionValue`, `transform`, `mix`, …).
- `motion`: a namespace of components (`<motion.div>`, `<motion.li>`,
  `<motion.circle>`, …) **and** a modifier (`<div {{motion animate=(hash x=1)}}>`).
  Both take the same options as Motion for React's `motion` component props
  (`initial`, `animate`, `exit`, `variants`, `transition`, `whileHover`,
  `whileTap`/`whilePress`, `whileFocus`, `whileInView`, `whileDrag`,
  `viewport`, `layout`, `layoutId`, `drag*`, `on*` callbacks, `style`, …).
  Components take them as `@args`; the modifier as named args.
- `<Motion @tag="li">`: the generic component.
- `<AnimatePresence>`, `<MotionConfig>`, `<LayoutGroup>`, `<MotionText @value=>`.
- Hook equivalents in `src/-private/hooks.ts`: functions that subscribe take
  a destroyable owner first (usually `this`): `useScroll(this, opts)`,
  `useInView(this, ref, opts)`, `useAnimate(this)`, `useTime(this)`,
  `useAnimationFrame(this, cb)`, `useMotionValueEvent(this, mv, event, cb)`,
  `useAnimationControls(this)`, plus `useTransform`, `useSpring`,
  `useMotionTemplate`, `useVelocity`, `useMotionValue`, `useCycle`,
  `useReducedMotion`, `DragControls`/`useDragControls`, `trackedValue`.
- `createRef()` returns a `MotionRef` (`{ current }`) that is also a modifier:
  `<div {{this.ref}}>`.

## Runtime (`src/-private`)

- `state.ts` — `MotionState`, one per motion element. Owns a motion-dom
  `HTMLVisualElement`/`SVGVisualElement`. Because modifiers install child-first
  and before parents exist, new states are batched and flushed in Ember's
  `afterRender` queue (still before paint): created parents-first (so a child
  finds its parent VisualElement for variants), mounted children-first, then
  `animationState.animateChanges()` children-first, mirroring React's effect
  order. Prop changes are also batched to the same flush.
- `modifier.ts` — the custom modifier manager. All args are read (and
  `(hash)`/`(array)` values deep-copied with `snapshotValue`) on install and
  update, which entangles autotracking and gives Motion fresh objects.
- `context.ts` — Glimmer has no context API reaching modifiers, so providers
  (`MotionConfig`, `AnimatePresence`, `LayoutGroup`) render a pair of empty
  comment nodes around their block; elements find providers by walking
  previous siblings and ancestors in the DOM.
- `presence.ts` — exit animations. Glimmer removes DOM *before* modifier
  destructors run, so `<AnimatePresence>` watches its container with a
  MutationObserver, re-inserts a removed direct child where it was, runs the
  exit animations of every motion element inside it, then removes it.
  Supports `initial={false}`, `custom`, `mode="sync" | "wait" | "popLayout"`,
  `onExitComplete`.
- `layout.ts` + `scheduler.ts` — projection (layout animations, `layoutId`,
  drag measuring). React measures in getSnapshotBeforeUpdate; here a task is
  scheduled into the `render` queue at the start of every run loop (before
  Glimmer re-renders) that calls `projection.willUpdate()`, and the flush
  calls `projection.root.didUpdate()` after rendering.
- `features/*` — Feature classes ported from framer-motion (animation, exit,
  hover, press, focus, inView, pan, drag), registered with
  `setFeatureDefinitions`.

## Tests

`pnpm test` builds with Vite and runs QUnit in headless Chrome via testem
(set `CI=true` when running as root in a container). Tests import the addon
as `ember-motion` (aliased to `src/index.ts`). Ported suites live in
`tests/ported/react/**` and `tests/ported/vue/**`; each ported file credits
its source path.

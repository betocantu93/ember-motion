# Porting notes: AnimatePresence, MotionConfig, LayoutGroup, layout animations

Ports live in `tests/ported/react/presence-layout/` and
`tests/ported/vue/presence-layout/`.

## Ember adaptations

- **Keys.** React tracks AnimatePresence children by `key`. Here the top-level
  nodes of the `<AnimatePresence>` block are the children; keyed swaps become
  `{{#each (array this.key) key="@identity"}}`.
- **Re-entry is a new element.** When React re-adds a child that's still
  exiting, the same element re-enters. In Glimmer, re-adding renders a new
  element while the old one finishes its exit. The "re-entry" tests check the
  new element. The inert test checks that the re-entering element isn't inert,
  instead of checking that inert was removed.
- **mode="wait".** Ember renders the entering child right away, hidden with
  `display: none` until the exits finish. "Only one child at a time" counts
  visible children.
- **Removed content doesn't re-render.** After removal, Glimmer no longer
  renders the child. `usePresence`'s `isPresent`/`safeToRemove`/`custom` are
  read from JavaScript (or an `onExit` callback), not from templates.
- **Real layout.** jsdom tests that mocked `getBoundingClientRect` use real,
  absolutely positioned boxes. ember-qunit scales `#ember-testing` to 50%.
  Projection, like framer-motion, doesn't correct for transformed ancestors
  that aren't motion elements, so tests that check layout animations on screen
  use `setupUnscaledContainer` (ember-qunit's full-screen container mode).
- **Manual frames.** `MotionGlobalConfig.useManualTiming`/`stepFrames` become
  real time, with short transitions and `until()` polling.
- **Sync checks after a commit.** Where React asserts straight after
  `rerender()`, before Motion's microtask-scheduled layout update, the port
  changes state inside `run()` and asserts synchronously.
- **#2362 takeover opacity.** In jsdom no shared-layout animation runs (every
  box is 0×0). In Chrome the takeover's crossfade mixes the rendered opacity
  from the previous lead, so the port checks that the element's own opacity
  value isn't replaying `initial`.
- **MotionConfig / LayoutGroup consumers.** There's no context to read. The
  consumer is a motion element: its VisualElement's `props.transition`, or its
  projection node's namespaced `layoutId`.
- **Shared motion values.** "Animates a component out after having an
  animation cancelled" reads each element's computed opacity instead of one
  motion value. Each re-entry is a new element, and sharing a value between
  them makes one element's exit interrupt the other's.

## Not ported

### framer-motion

- `AnimatePresence.test.tsx`: "Removes child when motion components inside
  unmount during exit (#3243)". Glimmer tears down a removed child's
  component, so it can't re-render without its motion element while exiting.
- `AnimatePresence.test.tsx`: the `MotionConfig isStatic` part of "Animation
  controls children of initial={false}". ember-motion has no `isStatic`; the
  rest of that test is ported.
- `exit-without-animations.test.tsx`: tests LazyMotion/`m` feature bundles.
- `mount-while-exiting.test.tsx`: the Suspense and StrictMode cases, and "a
  motion component first rendered by an exiting child". An exiting child is no
  longer rendered by Glimmer. "Exits when removed" is ported.
- `inert.test.tsx`: "doesn't forward refs" (React forwardRef). In Ember the
  motion element is the child root, which the base inert test covers.
- `on-exit-complete-timing.test.tsx`: StrictMode effect repeats only.
- `pop-child-container-move.test.tsx`: "measures every popped element before
  correcting any". It counts mocked reads and writes of the injected style
  sheet; ember-motion pins popped elements with inline styles.
- `pop-child-document.test.tsx`: renders React into an iframe document, which
  `render()` can't do.
- `pop-child-ref.test.tsx`: a React 18.3 `ref`-prop warning.
- `reentry-during-exit.test.tsx`: "an exit that resolves after re-entry doesn't
  report exit complete". It provides `PresenceContext` directly, which has no
  public Ember equivalent.
- `use-presence.test.tsx`: all ported, against the new `usePresence` handle.
- `MotionConfig/index.test.tsx`: `isValidProp` (Ember passes attributes with
  `...attributes`, not props). "reducedMotion warning fires": motion-dom's
  `warnOnce` fires once per page, so the result depends on which test runs
  first. The warning is seen in the browser log.
- `projection/__tests__/layout-id-change.test.tsx`: "joins the new stack once
  in StrictMode", and the `SwitchLayoutGroupContext` crossfade test (no Ember
  API for SwitchLayoutGroupContext).
- `shared-layout-snapshot-before-commit.test.tsx`: "a discarded render doesn't
  leave the lead mid-update" (Suspense).
- `motion/__tests__/projection-node.test.tsx`: LazyMotion, custom
  `ProjectionNode` bundles, `createProjectionNode` bundles, async features,
  SwitchLayoutGroupContext and `motion.create(Fragment)`. The
  `data-framer-portal-id` check is also skipped: it is a React prop that
  motion-dom reads from the props, while in Ember it's only a DOM attribute.
- `LayoutGroup/__tests__/relative-child-measurements.test.tsx`: it counts
  motion-dom's internal `getBoundingClientRect` reads under manual frame
  stepping. That is motion-dom behaviour, not ember-motion's integration.
- `projection/__tests__/layer-budget`, `projection-writes`,
  `transformed-ancestor-reads`: not in this area's brief (motion-dom internals).

### motion-v

- `animate-presence/__tests__/exit-session.test.ts` and
  `motion-state-exit.test.ts`: unit tests of motion-v's internal
  `ExitSession` and `ExitFeature` classes with mocked animation state.
- `animate-presence/__tests__/keepalive.test.tsx`: Vue KeepAlive.
- `components/__tests__/use-presence.test.ts`: "runs onEnter when a v-show
  element comes back mid-exit" (v-show). The rest is ported.
- `exit-races.test.tsx` "leaves twice": the v-show half is replaced by an
  enclosing `{{#if}}`.
- `layout-parity.test.ts`: "snapshots the current layoutId lead when a new
  projection is initialized" spies on motion-v's mount order, which differs by
  design. The LayoutGroup membership test spies on the real group (no mocked
  context); `hasEverUpdated` and lazy-listener internals aren't asserted.

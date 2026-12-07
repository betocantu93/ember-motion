# Porting notes: core motion component (`motion`)

Ported suites live in `tests/ported/react/motion/`, `tests/ported/react/animation/`
and `tests/ported/vue/motion/`. Shared helpers (frames, manual clock,
pointer events) are in `tests/ported/react/motion/-utils.ts`.

## How React/Vue idioms were translated

- `render` + `rerender(<Same />)` (for StrictMode) → one `render()`.
- Prop changes → a `trackedObject` read by the template, then `settled()`.
- "Re-render with equal props" → an arg recomputed from a tracked value that
  doesn't change its result (setting a tracked value to the same value
  doesn't invalidate in Ember).
- `motion.create(Fragment)` (no element) → a plain `<motion.div>` wrapper.
- A Suspense boundary that mounts a child late → `{{#if}}` toggled later.
- `useAnimation()` → `useAnimation(this.owner)` / `useAnimationControls(this.owner)`;
  `useEffect` → code after `await render()`.
- `jest.fn()`/`jest.spyOn` → small spies that patch the method.
- jsdom's `toHaveStyle` → `element.style` or `getComputedStyle` (colours are
  compared as the browser computes them).
- `v-motion` → `{{motion}}`; `createPresetDirective` → `(modifier motion ...)`,
  with args given where it's used overriding the preset's.

## Adapted tests

- variant "when: beforeChildren": the parent gets `@style={{hash opacity=0}}`.
  jsdom has no computed opacity so the parent animated from 0 there; in a
  browser it reads 1 and has nothing to animate, so children didn't wait.
- animate-prop "doesn't render unseen values before their origin is read" and
  "renders an independent transform's base…": Ember writes the first render in
  the same `afterRender` flush that mounts the element, so only the
  after-mount values are checked.
- component-svg "MotionValue can be used for transform attribute on g": uses
  `translate(50px, 50px)`, as Chrome rejects a CSS transform without units.
- component "layout animations interrupt jump": shortened (1s layout
  transition, measured 0.5s in) and actually awaited (upstream never awaits it).
- motion-v svg.test: motion-v is on motion-dom 14 and renders style motion
  values (`stroke`, `strokeWidth`) on SVG as attributes. motion-dom 15 writes
  an SVG value the browser supports as CSS to `style` once it changes, so the
  port checks the computed value follows the motion value and that `opacity`
  is never an attribute.
- motion-v fx.test: only the client-side marker normalisation is ported, for
  `<motion.div>`, `<motion.svg>`, `<motion.input>`, `<Motion>` and `{{motion}}`.

## Skipped

- animate-prop: "Resets/Keeps motion values after Suspense remount" and the
  whole "Suspense boundary re-suspends and reveals memoized content" block:
  React Suspense/re-suspension semantics.
- component: "renders custom component" (`motion.create(Component)` with
  forwardRef); "it can render (nested components) inside StrictMode".
- custom.test.tsx (all): `motion.create(Component)`, `forwardMotionProps`,
  children-as-function; its SVG viewBox case duplicates component-svg's
  "animates viewBox".
- static-prop.test.tsx (all) and rerender-unchanged-props' three `isStatic`
  cases: ember-motion has no `MotionConfig isStatic` (a Framer-canvas mode).
- rerender-unchanged-props "custom components render when their parent does":
  `motion.create(Component)`.
- transition-out "(StrictMode: %s)" parameter: StrictMode double-mounting.
- motion-v fx.test SSR, `asChild`, `m`/`M`, `motion.create` and Reorder cases:
  SSR / Vue-specific components (Reorder belongs to its own area).
- motion-v v-motion: `createMotionDirective` with/without feature bundles,
  custom feature bundles, `getSSRProps` (SSR), `MotionPlugin` (Vue app
  plugin), and the VNode-prop-vs-binding cases (Vue directive mechanics; the
  equivalent override is covered by the `(modifier motion)` preset tests).

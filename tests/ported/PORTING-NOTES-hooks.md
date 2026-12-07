# Porting notes: hooks and motion values

Ported from framer-motion (packages/framer-motion/src) and motion-v (MIT).
React ports: `tests/ported/react/hooks/`. Vue ports: `tests/ported/vue/hooks/`.

## Skipped tests

- framer `useSpring` "with MotionConfig isStatic": Ember hooks take an owner, not a render context, so they can't read `<MotionConfig>`.
- framer `useInView` / `useAnimate` / `useScopeMotion` StrictMode tests: React StrictMode double-invocation has no Ember equivalent.
- framer `useTransform` "maintains keys across renders": this guards React hook-call order. Only the keys assertion was kept.
- framer `useFollowValue` tween-duration test: motion-dom doesn't convert the FollowAnimation tween duration from seconds to ms (an upstream quirk), so the assertion isn't meaningful here.
- motion-v `use-transform` "reactive value changes via Vue ref": tests Vue ref reactivity. Ember uses a `@cached` getter instead, which is covered in the React ports.
- motion-v `useScroll` reactive-options tests (getter/computed) and the tests that inspect a mocked `scroll()` for axis/offset/defaults: Ember can't mock ES modules and has no effects outside rendering. They were replaced with behavioural tests on real scroll containers.
- motion-v `value/scroll/__tests__/offsets.test.ts`: it tests a motion-v internal utility whose shape differs from ours.
- No `use-time`, `use-combine-values` or `use-reduced-motion` test suites exist in either source tree, so none were ported.

## Adaptations

- React tests that re-render with new hook arguments use a `@cached` getter that creates the value again. `useSpring` / `useFollowValue` receive a child destroyable owner that is destroyed when the getter recomputes.
- `IntersectionObserver` is replaced by a mock (with one real-IO smoke test). Measurement mocks are replaced by real layout using inline-styled containers.
- The frame count in "stops animations when unmounted" is checked after teardown settles, because Ember teardown is asynchronous.
- Motion's `invariant` is stripped from the production-like Vite build, so `animate('div')` with no match is checked for not animating outside the scope instead of for throwing.
- Transforms can run via WAAPI on the compositor, so assertions also accept `getAnimations().length > 0` where inline styles stay empty.

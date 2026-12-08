---
layout: home
title: Production-grade animations for Ember
titleTemplate: ember-motion

hero:
  name: ember-motion
  text: Production-grade animations for Ember
  tagline: Springs, gestures, layout and scroll animations as plain Glimmer components and modifiers. Declare where things should be, and let the engine work out how they get there.
  image:
    src: /hero.webp
    alt: Live ember-motion examples from the docs - a glass tab bar, a liquid lens, a morphing menu, a 3D tilt card and liquid controls
  actions:
    - theme: brand
      text: Quick start
      link: /docs/quick-start
    - theme: alt
      text: Read the guide
      link: /docs/

features:
  - icon: '<svg viewBox="0 0 24 24"><path d="m8 7-5 5 5 5"/><path d="m16 7 5 5-5 5"/><path d="m13.5 4-3 16"/></svg>'
    title: Declarative by default
    details: Describe the end state with <code>&lt;Motion&gt;</code> components or the <code>{{motion}}</code> modifier. No timelines to wire up, no imperative cleanup.
    link: /docs/motion-component
  - icon: '<svg viewBox="0 0 24 24"><path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11"/><path d="M12 10.5V9a1.5 1.5 0 0 1 3 0v2"/><path d="M15 11a1.5 1.5 0 0 1 3 0v3.5a6 6 0 0 1-6 6h-.6a5 5 0 0 1-4-2L5 15.2a1.5 1.5 0 0 1 2.3-1.9L9 15"/></svg>'
    title: Gestures
    details: Hover, press, focus, drag and in-view states that feel physical, with velocity handed straight to the next animation.
  - icon: '<svg viewBox="0 0 24 24"><rect x="3" y="3" width="8" height="8" rx="2"/><rect x="13" y="13" width="8" height="8" rx="2" stroke-dasharray="2.5 2.5"/><path d="M13.5 6.5H17a1 1 0 0 1 1 1V10"/><path d="m16 8 2 2 2-2"/></svg>'
    title: Layout animations
    details: Change size, order or position in your template and the transition is animated for you, using transforms rather than layout thrash.
  - icon: '<svg viewBox="0 0 24 24"><rect x="3" y="5" width="11" height="14" rx="2.5"/><path d="M17 12h4"/><path d="m19 9.5 2.5 2.5-2.5 2.5"/><path d="M17 6.5v0M17 17.5v0"/></svg>'
    title: Exit animations
    details: Wrap conditional content in <code>&lt;AnimatePresence&gt;</code> and elements finish their exit before they leave the DOM.
  - icon: '<svg viewBox="0 0 24 24"><rect x="7" y="2.5" width="10" height="19" rx="5"/><path d="M12 6.5v4"/><path d="m9.8 15 2.2 2.2 2.2-2.2"/></svg>'
    title: Scroll-linked animations
    details: Bind any value to scroll progress, or trigger animations as elements enter the viewport. Runs off the main thread where the browser allows.
  - icon: '<svg viewBox="0 0 24 24"><path d="M2.5 17c2.2 0 2.6-11 5.2-11s2.4 8.5 4.6 8.5 1.9-4.6 3.7-4.6 1.6 2.3 3 2.3h2.5"/><path d="M2.5 20.5h19" stroke-dasharray="1.5 3"/></svg>'
    title: Built on Motion's engine
    details: Hardware-accelerated where possible, real spring physics everywhere else. The same battle-tested core, with an Ember-native API on top.
    link: /docs/animation
---

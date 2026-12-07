import { array } from '@ember/helper';
import { modifier } from 'ember-modifier';
import { animate, inView } from 'ember-motion';

// Fade each `.reveal` child in as it enters the scrolling container,
// and back out when it leaves.
const revealChildren = modifier((root: HTMLElement) => {
  const items = root.querySelectorAll('.reveal');
  return inView(
    items,
    (element) => {
      animate(element, { opacity: 1, x: 0 }, { type: 'spring', bounce: 0.3 });
      return () => animate(element, { opacity: 0, x: -40 }, { duration: 0.2 });
    },
    { root, amount: 0.6 },
  );
});

<template>
  <ul
    class="list card"
    style="width: min(100%, 320px); height: 200px; overflow-y: auto; padding: 12px"
    {{revealChildren}}
  >
    {{#each
      (array
        "Amber"
        "Ember"
        "Flame"
        "Spark"
        "Glow"
        "Ash"
        "Cinder"
        "Blaze"
        "Smoke"
        "Coal"
      )
      as |name|
    }}
      <li
        class="list-item reveal"
        style="opacity: 0; transform: translateX(-40px)"
      >{{name}}</li>
    {{/each}}
  </ul>
</template>

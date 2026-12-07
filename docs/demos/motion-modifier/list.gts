import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

const list = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.08 } },
};

const item = {
  hidden: { opacity: 0, x: -30 },
  visible: { opacity: 1, x: 0 },
};

<template>
  {{! Plain elements, existing markup: just add the modifier }}
  <ul class="list" {{motion variants=list initial="hidden" animate="visible"}}>
    <li
      class="list-item"
      {{motion variants=item whileHover=(hash x=6)}}
    >Tomato</li>
    <li
      class="list-item"
      {{motion variants=item whileHover=(hash x=6)}}
    >Cucumber</li>
    <li
      class="list-item"
      {{motion variants=item whileHover=(hash x=6)}}
    >Cheese</li>
  </ul>
</template>

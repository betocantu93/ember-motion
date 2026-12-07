import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

// CSS variable names aren't valid `hash` keys, so build the target in JS.
const spin = { '--hue': ['0deg', '360deg'] };

const forever = Infinity;

<template>
  <motion.div
    class="stage-row"
    style="--hue: 0deg"
    @animate={{spin}}
    @transition={{hash duration=4 ease="linear" repeat=forever}}
  >
    <div class="box" style="filter: hue-rotate(var(--hue))"></div>
    <div class="box alt" style="filter: hue-rotate(var(--hue))"></div>
    <div class="ball hot" style="filter: hue-rotate(var(--hue))"></div>
  </motion.div>
</template>

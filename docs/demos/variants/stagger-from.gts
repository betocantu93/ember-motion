import { motion, stagger } from 'ember-motion';

const grid = {
  hidden: {},
  visible: { transition: { delayChildren: stagger(0.05, { from: 'center' }) } },
};

const cell = {
  hidden: { opacity: 0, scale: 0 },
  visible: { opacity: 1, scale: 1 },
};

const cells = Array.from({ length: 25 }, (_, i) => i);

<template>
  <motion.div
    style="display: grid; grid-template-columns: repeat(5, 40px); gap: 10px"
    @variants={{grid}}
    @initial="hidden"
    @animate="visible"
  >
    {{#each cells}}
      <motion.div class="box sm" style="--demo-size: 40px" @variants={{cell}} />
    {{/each}}
  </motion.div>
</template>

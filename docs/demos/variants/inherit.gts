import { motion } from 'ember-motion';

const parent = {
  rest: { scale: 1 },
  hover: { scale: 1.05 },
};

const icon = {
  rest: { rotate: 0 },
  hover: { rotate: 90 },
};

<template>
  <motion.div
    class="card stage-row"
    style="cursor: pointer; justify-content: space-between"
    @variants={{parent}}
    @initial="rest"
    @whileHover="hover"
  >
    <h4>Hover me</h4>
    <div class="stage-row" style="--demo-gap: 12px">
      {{! Follows the parent's "hover" label }}
      <motion.div class="box sm" @variants={{icon}} />
      {{! Opts out with @inherit=false and animates on its own }}
      <motion.div
        class="box sm alt"
        @inherit={{false}}
        @variants={{icon}}
        @initial="rest"
        @whileHover="hover"
      />
    </div>
  </motion.div>
</template>

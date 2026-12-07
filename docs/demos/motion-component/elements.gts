import { hash } from '@ember/helper';
import { motion, Motion } from 'ember-motion';

<template>
  <div class="stage-row">
    <motion.div
      class="box"
      @initial={{hash opacity=0 y=30}}
      @animate={{hash opacity=1 y=0}}
    >div</motion.div>
    <motion.button
      type="button"
      class="btn primary"
      @whileHover={{hash scale=1.1}}
      @whileTap={{hash scale=0.9}}
    >motion.button</motion.button>
    <Motion
      @tag="section"
      class="box alt"
      @initial={{hash opacity=0 rotate=-90}}
      @animate={{hash opacity=1 rotate=0}}
      @transition={{hash delay=0.2}}
    >Motion</Motion>
  </div>
</template>

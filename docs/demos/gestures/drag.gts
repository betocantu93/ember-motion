import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-row" style="--demo-gap: 48px">
    <motion.div
      class="box"
      @drag={{true}}
      @whileDrag={{hash scale=1.1 rotate=6}}
      @dragTransition={{hash bounceStiffness=500 bounceDamping=20}}
    >free</motion.div>
    <motion.div
      class="box alt"
      @drag="x"
      @dragSnapToOrigin={{true}}
      @whileDrag={{hash scale=0.9}}
    >x only</motion.div>
  </div>
</template>

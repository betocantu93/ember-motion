import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-row">
    <motion.button
      type="button"
      class="box"
      style="border: 0; cursor: pointer"
      @whileHover={{hash scale=1.15}}
      @whileTap={{hash scale=0.85 rotate=-8}}
    >tap</motion.button>
    <motion.div
      class="box alt"
      @drag={{true}}
      @dragSnapToOrigin={{true}}
      @whileDrag={{hash scale=1.1 rotate=12}}
    >drag</motion.div>
  </div>
</template>

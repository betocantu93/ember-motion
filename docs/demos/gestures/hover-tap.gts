import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <motion.button
    type="button"
    class="btn primary"
    style="height: 48px; padding: 0 28px; font-size: 15px"
    @whileHover={{hash scale=1.1}}
    @whileTap={{hash scale=0.9}}
    @transition={{hash type="spring" bounce=0.5 visualDuration=0.2}}
  >
    Press me
  </motion.button>
</template>

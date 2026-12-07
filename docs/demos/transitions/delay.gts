import { array, hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-row">
    {{#each (array 0 0.2 0.4 0.6) as |delay|}}
      <motion.div
        class="box sm"
        @initial={{hash opacity=0 y=40}}
        @animate={{hash opacity=1 y=0}}
        @transition={{hash duration=0.5 delay=delay}}
      />
    {{/each}}
  </div>
</template>

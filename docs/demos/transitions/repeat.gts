import { array, hash } from '@ember/helper';
import { motion } from 'ember-motion';

const forever = Infinity;

<template>
  <div class="stage-col" style="gap: 20px; align-items: stretch; width: 340px">
    {{#each (array "loop" "reverse" "mirror") as |type|}}
      <div style="display: flex; align-items: center; gap: 12px">
        <code style="width: 70px">{{type}}</code>
        <motion.div
          class="ball sm"
          @initial={{hash x=0 rotate=0}}
          @animate={{hash x=200 rotate=180}}
          @transition={{hash
            duration=1
            ease="easeInOut"
            repeat=forever
            repeatType=type
            repeatDelay=0.3
          }}
          style="border-radius: 30%"
        />
      </div>
    {{/each}}
  </div>
</template>

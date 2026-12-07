import { array, hash } from '@ember/helper';
import { motion } from 'ember-motion';

const forever = Infinity;

<template>
  <div class="stage-row">
    <motion.div
      class="box"
      @animate={{hash
        scale=(array 1 1.4 1.4 1 1)
        rotate=(array 0 0 180 180 0)
        borderRadius=(array "20%" "20%" "50%" "50%" "20%")
      }}
      @transition={{hash
        duration=2
        ease="easeInOut"
        times=(array 0 0.2 0.5 0.8 1)
        repeat=forever
        repeatDelay=0.5
      }}
    />
  </div>
</template>

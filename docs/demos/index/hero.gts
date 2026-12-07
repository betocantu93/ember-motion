import { array, hash } from '@ember/helper';
import { motion } from 'ember-motion';

const row = {
  hidden: {},
  visible: { transition: { staggerChildren: 0.12, delayChildren: 0.1 } },
};

const forever = Infinity;

const item = {
  hidden: { opacity: 0, y: 60, scale: 0.4, rotate: -45 },
  visible: {
    opacity: 1,
    y: 0,
    scale: 1,
    rotate: 0,
    transition: { type: 'spring', bounce: 0.5, visualDuration: 0.6 },
  },
};

<template>
  <motion.div
    class="stage-row"
    @variants={{row}}
    @initial="hidden"
    @animate="visible"
  >
    <motion.div
      class="box alt"
      @variants={{item}}
      @whileHover={{hash scale=1.1 rotate=10}}
      @whileTap={{hash scale=0.9}}
    />
    <motion.div
      class="box"
      @variants={{item}}
      @drag={{true}}
      @dragSnapToOrigin={{true}}
      @whileDrag={{hash scale=1.15}}
    >drag</motion.div>
    <motion.div @variants={{item}}>
      <motion.div
        class="ball hot"
        @animate={{hash y=(array 0 -30 0)}}
        @transition={{hash
          duration=1.2
          repeat=forever
          ease="easeInOut"
          delay=1
        }}
      />
    </motion.div>
  </motion.div>
</template>

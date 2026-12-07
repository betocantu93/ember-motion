import { hash } from '@ember/helper';
import { motion, MotionConfig } from 'ember-motion';

<template>
  <MotionConfig
    @transition={{hash type="spring" bounce=0.6 visualDuration=0.6}}
  >
    <div class="stage-row">
      <motion.div class="box" @initial={{hash y=-80}} @animate={{hash y=0}} />
      <motion.div
        class="box alt"
        @initial={{hash scale=0}}
        @animate={{hash scale=1}}
      />
      {{! Its own @transition overrides the config }}
      <motion.div
        class="ball hot"
        @initial={{hash x=80}}
        @animate={{hash x=0}}
        @transition={{hash duration=1 ease="easeOut"}}
      />
    </div>
  </MotionConfig>
</template>

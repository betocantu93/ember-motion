import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-col">
    <motion.div
      class="box"
      @drag="x"
      @dragConstraints={{hash left=-160 right=160}}
      @dragTransition={{hash
        power=0.3
        timeConstant=200
        bounceStiffness=300
        bounceDamping=20
      }}
    >fling</motion.div>
    <p style="margin: 0; color: var(--vp-c-text-2)">Fling the box sideways.</p>
  </div>
</template>

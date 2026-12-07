import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <motion.div
    class="box"
    @initial={{hash opacity=0 scale=0.5}}
    @animate={{hash opacity=1 scale=1}}
    @transition={{hash duration=0.6 type="spring" bounce=0.4}}
  />
</template>

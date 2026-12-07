import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <motion.div
    class="box"
    @animate={{hash rotate=360}}
    @transition={{hash duration=1}}
  />
</template>

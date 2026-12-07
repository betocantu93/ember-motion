import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-row">
    <div
      class="box"
      {{motion
        initial=(hash opacity=0 scale=0.5)
        animate=(hash opacity=1 scale=1)
        whileHover=(hash rotate=45)
        whileTap=(hash scale=0.9)
      }}
    ></div>
  </div>
</template>

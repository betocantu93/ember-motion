import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

<template>
  <div class="stage-col">
    <motion.input
      type="text"
      placeholder="Focus me"
      aria-label="Example input"
      style="width: 220px; padding: 10px 14px; border-radius: 10px; border: 1.5px solid var(--vp-c-border); background: var(--demo-surface); outline: none"
      @whileFocus={{hash scale=1.08 borderColor="#ff5a1f"}}
    />
    <motion.a
      href="#"
      class="pill"
      @whileFocus={{hash scale=1.15}}
      @whileHover={{hash scale=1.15}}
    >Tab to me</motion.a>
  </div>
</template>

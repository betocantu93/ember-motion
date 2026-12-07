import type { TOC } from '@ember/component/template-only';
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

// Your own component: it only needs to spread `...attributes` onto the
// element that should animate.
const Badge: TOC<{ Element: HTMLSpanElement; Blocks: { default: [] } }> =
  <template>
    <span class="pill active" ...attributes>{{yield}}</span>
  </template>;

<template>
  <div class="stage-row">
    <Badge
      {{motion
        initial=(hash opacity=0 scale=0.5)
        animate=(hash opacity=1 scale=1)
        whileHover=(hash scale=1.15 rotate=-4)
        transition=(hash type="spring" bounce=0.5)
      }}
    >
      Hover the badge
    </Badge>
  </div>
</template>

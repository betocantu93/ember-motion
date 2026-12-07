---
title: Examples
description: A gallery of live, interactive ember-motion examples, from liquid glass to physics, layout and scroll, each with its full source.
aside: false
---

<script setup>
import { withBase } from 'vitepress';
import { groups, total } from './gallery.ts';
</script>

# Examples

{{ total }} examples of what ember-motion can do. Every card on this page is running live: hover it, drag it, click it. Open one to see its complete source, ready to drop into a `.gts` file.

<template v-for="group in groups" :key="group.id">

<h2 :id="group.id" tabindex="-1">{{ group.title }} <a class="header-anchor" :href="`#${group.id}`" :aria-label="`Permalink to ${group.title}`">&#8203;</a></h2>

<p>{{ group.lede }} <a :href="withBase(`/docs/examples/${group.id}`)">Open the page →</a></p>

<ExampleGallery :items="group.items" />

</template>

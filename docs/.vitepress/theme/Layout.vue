<script setup lang="ts">
import DefaultTheme from "vitepress/theme";
import HeroVisual from "./components/HeroVisual.vue";

const { Layout } = DefaultTheme;
</script>

<template>
  <Layout>
    <template #home-hero-image>
      <HeroVisual />
    </template>
  </Layout>
</template>

<script setup lang="ts">
import { nextTick, onBeforeUnmount, onMounted, ref, useSlots } from "vue";
import { withBase } from "vitepress";
import DemoFrame from "./DemoFrame.vue";

/**
 * A live Ember example. `name` is the demo's path in docs/demos, without
 * the extension. The default slot is shown as its code:
 *
 *   <EmberDemo name="animation/spring" title="Spring">
 *
 *   <<< @/demos/animation/spring.gts
 *
 *   </EmberDemo>
 */
const props = withDefaults(
  defineProps<{
    name: string;
    title?: string;
    height?: string;
    replayable?: boolean;
  }>(),
  { height: "320px", replayable: true },
);

const slots = useSlots();
const host = ref<HTMLElement | null>(null);
const error = ref<string | null>(null);
let teardown: (() => void) | undefined;

type DemosModule = { mount(element: Element, name: string): () => void };
let demos: Promise<DemosModule> | undefined;
const loadDemos = () =>
  (demos ||= import(
    /* @vite-ignore */ withBase("/demos/demos.js")
  ) as Promise<DemosModule>);

async function mount() {
  teardown?.();
  teardown = undefined;
  await nextTick();
  if (!host.value) return;
  try {
    const { mount } = await loadDemos();
    teardown = mount(host.value, props.name);
  } catch (e) {
    error.value = String(e);
  }
}

onMounted(mount);
onBeforeUnmount(() => teardown?.());
</script>

<template>
  <DemoFrame
    :title="props.title"
    :height="props.height"
    :replayable="props.replayable"
    @replay="mount"
  >
    <div ref="host" class="ember-demo" :data-demo="props.name" />
    <p v-if="error" class="ember-demo-error">{{ error }}</p>
    <template v-if="slots.default" #code>
      <slot />
    </template>
  </DemoFrame>
</template>

<style scoped>
.ember-demo {
  display: contents;
}
.ember-demo-error {
  color: var(--vp-c-danger-1);
  font-size: 13px;
}
</style>

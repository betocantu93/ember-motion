<script setup lang="ts">
import { ref, useSlots } from "vue";

/**
 * Frames a live example.
 *
 *   <DemoFrame title="Spring" height="280px" @replay="onReplay">
 *     <div class="stage-row"><div class="box"></div></div>
 *     <template #code> ...fenced code block... </template>
 *   </DemoFrame>
 *
 * The default slot is re-mounted every time "Replay" is pressed (it also
 * receives `replayKey` as a slot prop), and a `replay` event is emitted with
 * the new key.
 */
const props = withDefaults(
  defineProps<{
    /** Label shown in the toolbar. */
    title?: string;
    /** Minimum height of the stage (any CSS length). */
    height?: string;
    /** Show the Replay button. */
    replayable?: boolean;
  }>(),
  { height: "320px", replayable: true },
);

const emit = defineEmits<{ replay: [key: number] }>();
const slots = useSlots();

const replayKey = ref(0);
const codeOpen = ref(true);

function replay() {
  replayKey.value += 1;
  emit("replay", replayKey.value);
}

defineExpose({ replay });
</script>

<template>
  <figure class="demo-frame" :class="{ 'has-code': !!slots.code }">
    <figcaption class="demo-toolbar">
      <span class="demo-dots" aria-hidden="true"><i /><i /><i /></span>
      <span class="demo-title">{{ props.title ?? "Example" }}</span>
      <span class="demo-actions">
        <button
          v-if="slots.code"
          type="button"
          class="demo-action"
          :aria-pressed="codeOpen"
          @click="codeOpen = !codeOpen"
        >
          <svg viewBox="0 0 16 16" aria-hidden="true">
            <path d="M5.5 4 1.5 8l4 4M10.5 4l4 4-4 4" />
          </svg>
          Code
        </button>
        <button
          v-if="props.replayable"
          type="button"
          class="demo-action demo-replay"
          @click="replay"
        >
          <svg :key="replayKey" viewBox="0 0 16 16" aria-hidden="true">
            <path d="M2.5 8a5.5 5.5 0 1 0 1.8-4.07M2.5 2v3h3" />
          </svg>
          Replay
        </button>
      </span>
    </figcaption>

    <div class="demo-stage" :style="{ minHeight: props.height }">
      <div :key="replayKey" class="demo-stage-inner">
        <slot :replay-key="replayKey" />
      </div>
    </div>

    <div v-if="slots.code" v-show="codeOpen" class="demo-code">
      <slot name="code" />
    </div>
  </figure>
</template>

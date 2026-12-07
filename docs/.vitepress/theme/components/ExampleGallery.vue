<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from "vue";
import { withBase } from "vitepress";

/**
 * A grid of live example previews. Each card mounts its Ember demo only
 * while it's near the viewport, so a page of dozens stays light.
 *
 *   <ExampleGallery :items="[{ name, title, blurb, href, tags }]" />
 */
export interface GalleryItem {
  name: string;
  title: string;
  blurb: string;
  href: string;
  tags?: string[];
  /** Preview zoom, for demos taller than the card. Defaults to 0.6. */
  zoom?: number;
}

const props = defineProps<{ items: GalleryItem[] }>();

type DemosModule = { mount(element: Element, name: string): () => void };
let demos: Promise<DemosModule> | undefined;
const loadDemos = () =>
  (demos ||= import(
    /* @vite-ignore */ withBase("/demos/demos.js")
  ) as Promise<DemosModule>);

// Observe the preview frames: the hosts are `display: contents`, so they
// have no box of their own to intersect.
const frames = ref<HTMLElement[]>([]);
const hostOf = (frame: Element) =>
  frame.querySelector<HTMLElement>(".ember-demo")!;
const teardowns = new Map<Element, () => void>();
let observer: IntersectionObserver | undefined;

async function show(host: HTMLElement) {
  if (teardowns.has(host)) return;
  teardowns.set(host, () => {});
  const { mount } = await loadDemos();
  if (!teardowns.has(host)) return; // scrolled away while loading
  teardowns.set(host, mount(host, host.dataset.demo!));
}

function hide(host: Element) {
  teardowns.get(host)?.();
  teardowns.delete(host);
}

onMounted(() => {
  observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        const host = hostOf(entry.target);
        if (entry.isIntersecting) show(host);
        else hide(host);
      }
    },
    { rootMargin: "200px 0px" },
  );
  for (const frame of frames.value) observer.observe(frame);
});

onBeforeUnmount(() => {
  observer?.disconnect();
  for (const host of [...teardowns.keys()]) hide(host);
});
</script>

<template>
  <div class="example-gallery">
    <article
      v-for="(item, i) in props.items"
      :key="item.name"
      class="example-card"
      :style="{ '--i': i }"
    >
      <div ref="frames" class="example-preview">
        <div
          class="example-preview-inner demo-stage"
          :style="{ '--zoom': item.zoom ?? 0.6 }"
        >
          <div class="ember-demo" :data-demo="item.name" />
        </div>
      </div>
      <a class="example-meta" :href="withBase(item.href)">
        <span class="example-title">{{ item.title }}</span>
        <span class="example-blurb">{{ item.blurb }}</span>
        <span v-if="item.tags?.length" class="example-tags">
          <code v-for="tag in item.tags" :key="tag">{{ tag }}</code>
        </span>
        <span class="example-cta"
          >View code <span aria-hidden="true">→</span></span
        >
      </a>
    </article>
  </div>
</template>

<style scoped>
.example-gallery {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(320px, 1fr));
  gap: 24px;
  margin: 32px 0 48px;
}

.example-card {
  display: flex;
  flex-direction: column;
  border: 1px solid var(--vp-c-divider);
  border-radius: 18px;
  overflow: hidden;
  background: var(--vp-c-bg-elv);
  box-shadow: var(--em-shadow);
  transition:
    transform 0.5s var(--em-spring),
    box-shadow 0.3s,
    border-color 0.3s;
  animation: example-in 0.7s var(--em-spring) both;
  animation-delay: calc(var(--i) * 45ms);
}

.example-card:hover {
  transform: translateY(-4px);
  border-color: color-mix(in srgb, var(--em-ember) 45%, var(--vp-c-divider));
}

@keyframes example-in {
  from {
    opacity: 0;
    transform: translateY(16px) scale(0.98);
  }
}

@media (prefers-reduced-motion: reduce) {
  .example-card {
    animation: none;
    transition: none;
  }
}

/* Demos are designed for a ~640px stage; previews show them at 60%. */
.example-preview {
  position: relative;
  height: 240px;
  overflow: hidden;
  border-bottom: 1px solid var(--vp-c-divider);
  background:
    radial-gradient(
        circle,
        var(--demo-dot, rgba(120, 90, 70, 0.18)) 1px,
        transparent 1px
      )
      0 0 / 18px 18px,
    var(--demo-stage-bg, #fffefc);
}

.dark .example-preview {
  --demo-dot: rgba(255, 220, 200, 0.08);
  --demo-stage-bg: #151211;
}

.example-preview-inner {
  zoom: var(--zoom);
  height: calc(240px / var(--zoom));
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 0;
  overflow: hidden;
}

.ember-demo {
  display: contents;
}

.example-meta {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 16px 18px 18px;
  color: inherit;
  text-decoration: none !important;
  background-image: none !important;
  flex: 1;
}

.example-title {
  font-weight: 700;
  font-size: 16px;
  color: var(--vp-c-text-1);
}

.example-blurb {
  font-size: 14px;
  line-height: 1.5;
  color: var(--vp-c-text-2);
}

.example-tags {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-top: 4px;
}

.example-tags code {
  font-size: 11px;
  padding: 1px 7px;
  border-radius: 999px;
  background: var(--vp-c-brand-soft);
  color: var(--vp-c-brand-1);
}

.example-cta {
  margin-top: 6px;
  font-size: 13px;
  font-weight: 600;
  color: var(--vp-c-brand-1);
}

.example-cta span {
  display: inline-block;
  transition: transform 0.4s var(--em-spring);
}

.example-card:hover .example-cta span {
  transform: translateX(4px);
}
</style>

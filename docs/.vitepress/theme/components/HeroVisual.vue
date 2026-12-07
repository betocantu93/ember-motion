<template>
  <div class="hero-visual" aria-hidden="true">
    <div class="hv-glow" />
    <div class="hv-panel">
      <span class="hv-chip hv-chip-a"><b>rotate</b> 180</span>
      <span class="hv-chip hv-chip-b"><b>type</b> "spring"</span>

      <div class="hv-track">
        <i class="hv-shape hv-ghost hv-g3" />
        <i class="hv-shape hv-ghost hv-g2" />
        <i class="hv-shape hv-ghost hv-g1" />
        <i class="hv-shape" />
      </div>

      <div class="hv-sparks">
        <i v-for="n in 7" :key="n" />
      </div>

      <div class="hv-curve">
        <svg viewBox="0 0 300 80" preserveAspectRatio="none">
          <defs>
            <linearGradient id="hv-grad" x1="0" x2="1" y1="0" y2="0">
              <stop offset="0" stop-color="#FFB224" />
              <stop offset=".5" stop-color="#FF5A1F" />
              <stop offset="1" stop-color="#FF2E63" />
            </linearGradient>
          </defs>
          <path class="hv-curve-base" d="M0 20H300" />
          <path class="hv-curve-line" pathLength="1" :d="curve" />
        </svg>
        <span class="hv-curve-label">stiffness 300 · damping 12</span>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
// A damped spring response, sampled once at build time.
const z = 0.42;
const wd = Math.sqrt(1 - z * z);
const f = (t: number) =>
  1 - Math.exp(-z * t) * (Math.cos(wd * t) + (z / wd) * Math.sin(wd * t));
const curve = Array.from({ length: 61 }, (_, i) => {
  const x = (i / 60) * 300;
  const y = 70 - 50 * f((i / 60) * 13);
  return `${i ? 'L' : 'M'}${x.toFixed(1)} ${y.toFixed(1)}`;
}).join(' ');
</script>

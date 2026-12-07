// Magnetic buttons. Each button sits in a slightly larger zone; while the
// pointer is in it, a pair of useSpring values pulls the button toward the
// pointer. The label moves a bit further for parallax. Leaving sets the
// springs back to 0, and the low damping gives the wobble.
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, useSpring, useTransform } from 'ember-motion';

const wobbly = { stiffness: 190, damping: 9, mass: 0.5 };

interface MagnetSignature {
  Args: { label?: string };
  Element: HTMLButtonElement;
  Blocks: { default: [] };
}

class Magnet extends Component<MagnetSignature> {
  x = useSpring(0, wobbly);
  y = useSpring(0, wobbly);
  labelX = useTransform(this.x, (x: number) => x * 0.45);
  labelY = useTransform(this.y, (y: number) => y * 0.45);

  pull = (event: PointerEvent) => {
    const box = (event.currentTarget as HTMLElement).getBoundingClientRect();
    this.x.set((event.clientX - box.left - box.width / 2) * 0.4);
    this.y.set((event.clientY - box.top - box.height / 2) * 0.4);
  };

  release = () => {
    this.x.set(0);
    this.y.set(0);
  };

  <template>
    <div
      class="zone"
      {{on "pointermove" this.pull}}
      {{on "pointerleave" this.release}}
    >
      <motion.button
        type="button"
        aria-label={{@label}}
        @style={{hash x=this.x y=this.y}}
        @whileTap={{hash scale=0.92}}
        ...attributes
      >
        <motion.span
          @style={{hash x=this.labelX y=this.labelY}}
        >{{yield}}</motion.span>
      </motion.button>
    </div>
  </template>
}

<template>
  <div class="ex-magnet">
    <Magnet class="ghost">Read the docs</Magnet>
    <Magnet class="orb" @label="Play">
      <svg viewBox="0 0 24 24" aria-hidden="true"><path
          d="M9 6.5v11l9-5.5z"
        /></svg>
    </Magnet>
    <Magnet class="solid">Light the fire</Magnet>
  </div>

  <style>
    .ex-magnet {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: center;
    }
    .ex-magnet .zone {
      padding: 36px 20px;
    }
    .ex-magnet button {
      display: grid;
      place-items: center;
      height: 52px;
      padding: 0 26px;
      border-radius: 99px;
      font: 650 15px/1 var(--vp-font-family-base);
      white-space: nowrap;
      cursor: pointer;
      border: 1.5px solid transparent;
    }
    .ex-magnet button span {
      display: grid;
      place-items: center;
    }
    .ex-magnet button:focus-visible {
      outline: 2px solid var(--vp-c-brand-1);
      outline-offset: 3px;
    }
    .ex-magnet .ghost {
      color: var(--vp-c-text-1);
      background: var(--demo-surface, #fff);
      border-color: var(--vp-c-border);
    }
    :root.dark .ex-magnet .ghost {
      background: #241f1c;
    }
    .ex-magnet .solid {
      color: #fff;
      background: linear-gradient(100deg, #ff8a1a, #ff5a1f 50%, #ff2e63);
      box-shadow: 0 14px 28px -12px rgba(var(--em-glow), 0.9);
    }
    .ex-magnet .orb {
      width: 84px;
      height: 84px;
      padding: 0;
      color: #fff;
      background: var(--em-gradient);
      box-shadow:
        0 1px 0 rgba(255, 255, 255, 0.45) inset,
        0 16px 32px -12px rgba(var(--em-glow), 0.9);
    }
    .ex-magnet .orb svg {
      width: 34px;
      height: 34px;
      fill: currentColor;
    }
  </style>
</template>

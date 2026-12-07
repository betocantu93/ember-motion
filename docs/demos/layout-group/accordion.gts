import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, LayoutGroup } from 'ember-motion';

class Item extends Component<{ Args: { title: string } }> {
  @tracked isOpen = false;

  toggle = () => (this.isOpen = !this.isOpen);

  <template>
    <motion.li
      class="card"
      style="width: 100%; padding: 12px 16px; cursor: pointer; box-shadow: none"
      @layout={{true}}
      @layoutDependency={{this.isOpen}}
      @style={{hash borderRadius=16}}
      {{on "click" this.toggle}}
    >
      <motion.strong
        @layout="position"
        @layoutDependency={{this.isOpen}}
      >{{@title}}</motion.strong>
      {{#if this.isOpen}}
        <motion.p
          style="margin: 6px 0 0; font-weight: 400; font-size: 13px; color: var(--vp-c-text-2)"
          @layout="position"
          @initial={{hash opacity=0}}
          @animate={{hash opacity=1}}
        >
          Each item only measures when its own state changes, but the group
          makes its siblings measure and animate out of the way too.
        </motion.p>
      {{/if}}
    </motion.li>
  </template>
}

<template>
  <LayoutGroup>
    <ul class="list" style="width: 300px; gap: 10px">
      <Item @title="Springs" />
      <Item @title="Variants" />
      <Item @title="Layout" />
    </ul>
  </LayoutGroup>
</template>

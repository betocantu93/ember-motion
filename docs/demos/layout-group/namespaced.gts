import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, LayoutGroup } from 'ember-motion';

const eq = (a: unknown, b: unknown) => a === b;

class Tabs extends Component<{ Args: { tabs: string[] } }> {
  @tracked picked?: string;

  get selected() {
    return this.picked ?? this.args.tabs[0];
  }

  select = (tab: string) => (this.picked = tab);

  <template>
    <nav class="stage-row" style="--demo-gap: 4px">
      {{#each @tabs as |tab|}}
        <button
          type="button"
          class="pill"
          style="position: relative; background: transparent; border: 0; box-shadow: none; cursor: pointer"
          {{on "click" (fn this.select tab)}}
        >
          {{#if (eq tab this.selected)}}
            {{! Every Tabs uses the same layoutId: LayoutGroup @id keeps them apart }}
            <motion.div
              style="position: absolute; inset: 0; border-radius: 999px; background: var(--em-gradient); z-index: 0"
              @layoutId="highlight"
              @transition={{hash type="spring" visualDuration=0.3 bounce=0.2}}
            />
          {{/if}}
          <span
            style="position: relative; z-index: 1; color: {{if
              (eq tab this.selected)
              '#fff'
              'inherit'
            }}"
          >{{tab}}</span>
        </button>
      {{/each}}
    </nav>
  </template>
}

<template>
  <div class="stage-col">
    <LayoutGroup @id="fruit">
      <Tabs @tabs={{array "Apple" "Pear" "Plum"}} />
    </LayoutGroup>
    <LayoutGroup @id="veg">
      <Tabs @tabs={{array "Kale" "Leek" "Okra"}} />
    </LayoutGroup>
  </div>
</template>

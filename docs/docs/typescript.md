---
title: TypeScript & Glint
description: Use ember-motion with TypeScript and Glint, with typed components, arguments, element types, motion values and refs in .gts files.
---

# TypeScript & Glint

ember-motion is written in TypeScript and ships its own type declarations. With [Glint](https://typed-ember.gitbook.io/glint), templates in `.gts` files are type-checked too: wrong value types for known arguments and mismatched element types are caught in your editor.

## Setup

There's nothing to install beyond ember-motion itself. In a `.gts` file, import what you use and Glint picks up the types:

```gts
import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion } from 'ember-motion';

export default class Badge extends Component {
  <template>
    <motion.span @animate={{hash scale=1}} @whileHover={{hash scale=1.1}}>
      {{yield}}
    </motion.span>
  </template>
}
```

Types from Motion itself, such as `Variants`, `Transition`, `MotionValue`, `SpringOptions` and `AnimationPlaybackControls`, are re-exported along with the rest of the vanilla API:

```ts
import type { Variants, Transition, MotionValue } from 'ember-motion';
```

## Typed arguments

`<motion.*>`, `<Motion>` and the `{{motion}}` modifier all take the `MotionProps` type: the same props as Motion for React's `motion` component, plus a few Ember-specific additions (`@whilePress` and the `@onPress*` callbacks as aliases, `@custom`, `@inherit`). Glint checks the values you pass to these arguments, like the shape of a `@transition` or the signature of an `@onDragEnd` callback.

::: info
`MotionProps` also accepts arguments it doesn't know (it has a string index signature), so a misspelled argument name such as `@animat` isn't reported as an error. Double-check argument names if an animation silently does nothing.
:::

Use `MotionProps` to type your own components' arguments when you forward them:

```gts
import Component from '@glimmer/component';
import { motion, type MotionProps } from 'ember-motion';

interface PanelSignature {
  Element: HTMLElement;
  Args: {
    animate?: MotionProps['animate'];
    transition?: MotionProps['transition'];
  };
  Blocks: { default: [] };
}

export default class Panel extends Component<PanelSignature> {
  <template>
    <motion.section @animate={{@animate}} @transition={{@transition}} ...attributes>
      {{yield}}
    </motion.section>
  </template>
}
```

Variants and styles have their own types:

```ts
import type { Variants, MotionStyle } from 'ember-motion';

const variants: Variants = {
  hidden: { opacity: 0, y: 20 },
  visible: (i: number) => ({ opacity: 1, y: 0, transition: { delay: i * 0.05 } }),
};
```

## Element types

Each `motion` component knows the element it renders. `<motion.input>` renders an `HTMLInputElement`, `<motion.circle>` an `SVGCircleElement`, so `...attributes`, modifiers and event handlers on it are typed for that element:

```gts
export default class Search extends Component<{ Args: { onSearch: (query: string) => void } }> {
  update = (event: Event) => {
    const input = event.target as HTMLInputElement;
    this.args.onSearch(input.value);
  };

  <template>
    <motion.input type="search" @whileFocus={{hash scale=1.02}} {{on "input" this.update}} />
  </template>
}
```

Every HTML and SVG tag name is available on the `motion` namespace with its element type. `<Motion @tag="...">` is typed as a generic `Element`, since its tag is only known at runtime.

## Refs

`createRef<E>()` returns an `ElementRef<E>`: a `{ current: E | null }` object typed so Glint accepts it in modifier position, and only on a compatible element:

```gts
import { createRef, type ElementRef } from 'ember-motion';

export default class Dialog extends Component {
  panel: ElementRef<HTMLDialogElement> = createRef<HTMLDialogElement>();

  open = () => this.panel.current?.showModal();

  <template>
    <dialog {{this.panel}}>...</dialog>
  </template>
}
```

`createRef()` without a type argument gives an `ElementRef<HTMLElement>`.

## Motion values and hooks

The hook functions are generic over their values:

```ts
x = useMotionValue(0, this); // MotionValue<number>
color = useTransform(this.x, [0, 100], ['#ffb224', '#ff2e63']); // MotionValue<string>
label = useTransform(this.x, (v) => `${v}px`); // MotionValue<string>
scroll = useScroll(this); // { scrollY: MotionValue<number>, scrollYProgress: ..., ... }
```

Their option objects are exported as `UseScrollOptions` and `UseInViewOptions`, and `<MotionConfig>`'s arguments as `MotionConfigValue`.

## Template registry (loose mode)

Glint 2 type-checks strict-mode templates (`.gts`), which is what the examples in these docs use.

::: warning Not yet supported
ember-motion doesn't populate a template registry for classic `.hbs` templates (loose mode), and doesn't add re-exports to your app's `components` and `modifiers` folders. To use it from `.hbs` files, re-export what you need from your app (for instance `app/components/motion.ts` with `export { Motion as default } from 'ember-motion';`) and, with Glint 1, declare the registry entries yourself:

```ts
// types/glint.d.ts
import type { Motion, AnimatePresence, MotionConfig, LayoutGroup, MotionText } from 'ember-motion';

declare module '@glint/environment-ember-loose/registry' {
  export default interface Registry {
    Motion: typeof Motion;
    AnimatePresence: typeof AnimatePresence;
    MotionConfig: typeof MotionConfig;
    LayoutGroup: typeof LayoutGroup;
    MotionText: typeof MotionText;
  }
}
```

The `<motion.div>` namespace syntax needs strict mode; in `.hbs`, use `<Motion @tag="div">`.
:::

## Related

- [The motion component](/docs/motion-component)
- [`createRef`](/docs/create-ref)
- [Installation](/docs/installation)

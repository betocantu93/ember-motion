---
title: createRef
description: Element refs that double as modifiers, for passing DOM elements to drag constraints, scroll tracking, in-view detection and scoped animations.
---

# createRef

Several Motion APIs need a reference to a DOM element: the area a draggable is constrained to, the scrollable container `useScroll` tracks, the element `useInView` watches. In React these are `useRef` objects. In ember-motion, `createRef()` makes the equivalent, and the ref is also a modifier that fills itself in.

```gjs
import Component from '@glimmer/component';
import { createRef } from 'ember-motion';

export default class Example extends Component {
  container = createRef();

  <template>
    <div {{this.container}}></div>
  </template>
}
```

<EmberDemo name="create-ref/constraints" title="A ref as drag constraints" height="300px">

<<< @/demos/create-ref/constraints.gts

</EmberDemo>

## Usage

### Attaching a ref

Create the ref in a class field, then apply it as a modifier, with no arguments, to the element you want to reference. It works on plain elements and on `motion` components alike:

```gjs
<template>
  <section {{this.section}}>...</section>
  <motion.div {{this.box}} @animate={{hash x=100}} />
</template>
```

### Reading `.current`

A ref is a `{ current }` object. `current` is `null` until the element is inserted, then the element, then `null` again once it's removed:

```js
focusInput = () => this.input.current?.focus();
```

`current` is not tracked: templates and getters won't update when it changes. Read it in event handlers, actions and callbacks, after rendering.

To react when the element is attached or detached, subscribe with `onChange`. It returns an unsubscribe function:

```js
import { registerDestructor } from '@ember/destroyable';

// ...
constructor(owner, args) {
  super(owner, args);
  const stop = this.panel.onChange((element) => {
    if (element) element.scrollTop = 0;
  });
  registerDestructor(this, stop);
}
```

### Where refs are accepted

Anything in ember-motion that takes an element ref accepts the object from `createRef()`, and also any plain `{ current: element }` object:

| API                                                    | Ref is                                         |
| ------------------------------------------------------ | ---------------------------------------------- |
| [`@dragConstraints`](/docs/gestures)                   | The element a draggable must stay inside.      |
| [`useScroll`](/docs/use-scroll) `container`, `target`  | The scrollable element; the element to track.  |
| [`useInView`](/docs/use-in-view) (element and `root`)  | The element to watch; the scrolling ancestor.  |
| [`@viewport`](/docs/scroll-animations) `root`          | The scrolling ancestor for `@whileInView`.     |
| [`useAnimate`](/docs/use-animate)                      | Returns a ref, the scope for selectors.        |

The hooks wait for their refs: `useScroll` and `useInView` start once every ref they were given has an element, and restart if a ref moves to a different element.

```gjs
export default class Carousel extends Component {
  track = createRef();

  <template>
    <div class="track" {{this.track}}>
      <motion.div @drag="x" @dragConstraints={{this.track}} />
    </div>
  </template>
}
```

### Typing refs

`createRef` takes the element type as a parameter. The result, an `ElementRef`, is typed so Glint accepts it in modifier position:

```ts
import { createRef, type ElementRef } from 'ember-motion';

input: ElementRef<HTMLInputElement> = createRef<HTMLInputElement>();
```

See [TypeScript & Glint](/docs/typescript).

## API

| Member              | Description                                                                 |
| ------------------- | --------------------------------------------------------------------------- |
| `current`           | The attached element, or `null`.                                            |
| `onChange(listener)`| Call `listener(element \| null)` whenever the element changes. Returns an unsubscribe function. |

## Related

- [Gestures](/docs/gestures)
- [`useScroll`](/docs/use-scroll)
- [`useInView`](/docs/use-in-view)
- [`useAnimate`](/docs/use-animate)

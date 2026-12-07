---
title: LayoutGroup
description: Group motion elements so their layout animations run together, and namespace @layoutId so shared layout animations don't clash.
---

# LayoutGroup

`<LayoutGroup>` does two things for the [layout animations](/docs/layout-animations) inside it:

1. **Groups siblings.** When any layout element in the group is about to update, every layout element in the group measures too, so they animate together.
2. **Namespaces `@layoutId`.** With an `@id`, the group's shared layout ids only match each other, so several instances of a component can use the same `@layoutId` without animating between each other.

<EmberDemo name="layout-group/accordion" title="Grouping independent components" height="340px">

<<< @/demos/layout-group/accordion.gts

</EmberDemo>

## Usage

Import `LayoutGroup` and wrap the elements that should animate together:

```gjs
import { LayoutGroup } from 'ember-motion';

<template>
  <LayoutGroup>
    <Accordion />
    <Accordion />
  </LayoutGroup>
</template>
```

Like `<MotionConfig>`, it doesn't render an element of its own.

### Grouping siblings

By default ember-motion measures every layout element on every render, so siblings that move because another element changed size animate without any help. The exception is elements with a [`@layoutDependency`](/docs/layout-animations#controlling-measurements): they're only measured when their own dependency changes.

In the demo above, each item has its own tracked state and uses it as its `@layoutDependency`. Opening one changes only that item's dependency, so without a group its siblings wouldn't be measured and would jump to their new positions. Inside a `<LayoutGroup>`, the open item's update makes every item in the group measure, and they all animate.

### Namespacing layoutId

`@layoutId` is global by default. If a component like a tab bar uses `@layoutId="underline"` and you render it twice, the underline would animate between the two tab bars. Give each instance a group with a unique `@id`:

<EmberDemo name="layout-group/namespaced" title="Two tab bars, one layoutId" height="240px">

<<< @/demos/layout-group/namespaced.gts

</EmberDemo>

```gjs
<LayoutGroup @id="fruit"><Tabs @tabs={{this.fruit}} /></LayoutGroup>
<LayoutGroup @id="veg"><Tabs @tabs={{this.veg}} /></LayoutGroup>
```

Inside a group with an `@id`, an element's `@layoutId` becomes `"{groupId}-{layoutId}"`.

### Nesting

Groups inherit from their parent group by default: a nested group's `@id` is appended to its parent's (`"parent-child"`), and its elements join the parent's group. `@inherit` controls this:

| `@inherit` | Inherits id | Joins parent group |
| ---------- | ----------- | ------------------ |
| `true` (default) | Yes | Yes |
| `"id"` | Yes | No |
| `"group"` | No | Yes |
| `false` | No | No |

## Args

| Name | Type | Default | Description |
| ---- | ---- | ------- | ----------- |
| `@id` | `string` | | Namespace for the `@layoutId`s inside. |
| `@inherit` | `boolean \| "id" \| "group"` | `true` | What to inherit from a parent `LayoutGroup`. |

## Related

- [Layout animations](/docs/layout-animations)
- [motion component: Layout](/docs/motion-component#layout)

/**
 * Live examples for the docs. Each `*.gts` file in this folder is a demo,
 * named by its path (e.g. `quick-start/enter`). The docs site loads the
 * built bundle and calls `mount(element, name)`.
 */
import { registry } from './registry.ts';

export const { names, mount } = registry(
  import.meta.glob<{ default: object }>('./**/*.gts', { eager: true }),
);

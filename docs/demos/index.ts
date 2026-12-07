/**
 * Live examples for the docs. Each `*.gts` file in this folder is a demo,
 * named by its path (e.g. `quick-start/enter`). The docs site loads the
 * built bundle and calls `mount(element, name)`.
 */
import { renderComponent } from '@ember/renderer';

const demos = import.meta.glob<{ default: object }>('./**/*.gts', { eager: true });

export const names = Object.keys(demos).map((path) => path.slice(2, -4));

export function mount(element: Element, name: string): () => void {
  const demo = demos[`./${name}.gts`];
  if (!demo) {
    element.textContent = `Unknown demo: ${name}`;
    return () => {};
  }
  const result = renderComponent(demo.default, { into: element, owner: {} });
  return () => result.destroy();
}

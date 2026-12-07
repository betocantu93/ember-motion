import { renderComponent } from '@ember/renderer';

type Demos = Record<string, { default: object }>;

/**
 * Turns an `import.meta.glob` of demo modules into the `names` + `mount`
 * pair the docs site and scripts/check-demos.mjs expect.
 */
export function registry(demos: Demos, base = './') {
  const names = Object.keys(demos).map(
    (path) => base.slice(2) + path.slice(2, -4),
  );
  const byName = new Map(
    names.map((name, i) => [name, Object.values(demos)[i]!]),
  );

  function mount(element: Element, name: string): () => void {
    const demo = byName.get(name);
    if (!demo) {
      element.textContent = `Unknown demo: ${name}`;
      return () => {};
    }
    const result = renderComponent(demo.default, { into: element, owner: {} });
    return () => result.destroy();
  }

  return { names, mount };
}

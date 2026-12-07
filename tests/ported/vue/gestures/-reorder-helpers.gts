/**
 * Ported from motion-v src/components/reorder/__tests__/keyboard-helpers.tsx
 * (MIT, Copyright (c) 2024 Rick Huang).
 *
 * The original captures the group's context to register mocked layouts.
 * Here the items are laid out for real: stacked, or as a three-column grid
 * of 100px squares for the `grid` option.
 */
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { Reorder, type ReorderAxis } from 'ember-motion';
import { visualElementStore } from 'motion-dom';

export const byTestId = (id: string) =>
  document.querySelector(`[data-testid="${id}"]`) as HTMLElement;

export const order = () =>
  Array.from(document.querySelectorAll('#ember-testing li')).map((li) =>
    li.getAttribute('data-testid'),
  );

export const focused = () =>
  document.activeElement?.getAttribute('data-testid');

/**
 * A grabbed item has its whileDrag state active.
 */
export const isGrabbed = (element: Element) =>
  !!visualElementStore.get(element)?.animationState?.getState().whileDrag
    .isActive;

/**
 * Returns whether the key was left to the browser (not prevented).
 */
export async function press(
  element: Element,
  key: string,
  init: KeyboardEventInit = {},
) {
  const event = new KeyboardEvent('keydown', {
    key,
    bubbles: true,
    cancelable: true,
    ...init,
  });
  const result = element.dispatchEvent(event);
  await settled();
  return result;
}

export async function focus(element: HTMLElement) {
  element.focus();
  await settled();
}

export interface Spy {
  (...args: unknown[]): void;
  calls: unknown[][];
  lastCall: () => unknown[] | undefined;
}

export function spy(impl?: (...args: any[]) => void): Spy {
  const calls: unknown[][] = [];
  const fn = (...args: unknown[]) => {
    calls.push(args);
    impl?.(...args);
  };
  return Object.assign(fn, { calls, lastCall: () => calls[calls.length - 1] });
}

export interface GroupOptions {
  initial?: string[];
  axis?: ReorderAxis;
  dir?: 'rtl';
  grid?: boolean;
  onUpdateValues?: Spy;
  itemProps?: Record<string, any>;
  unrendered?: string[];
}

const inputId = (item: string) => `${item}-input`;
const defaultWhileDrag = { opacity: 0.5 };

export async function renderGroup(options: GroupOptions = {}) {
  const onUpdateValues = options.onUpdateValues ?? spy();
  const unrendered = options.unrendered ?? [];

  class State {
    @tracked items = options.initial ?? ['a', 'b', 'c'];
    get shown() {
      return this.items.filter((item) => !unrendered.includes(item));
    }
    onReorder = (newOrder: string[], moved: string) => {
      onUpdateValues(newOrder, moved);
      this.items = newOrder;
    };
  }
  const s = new State();
  const axis = options.axis ?? 'y';
  const groupStyle = options.dir ? { direction: options.dir } : undefined;
  const groupAttrStyle = options.grid
    ? 'display: grid; grid-template-columns: repeat(3, 100px); margin: 0; padding: 0; list-style: none'
    : 'margin: 0; padding: 0; list-style: none';
  const itemAttrStyle = options.grid
    ? 'height: 100px; overflow: hidden'
    : undefined;
  const p = options.itemProps ?? {};
  const whileDrag = p.whileDrag ?? defaultWhileDrag;

  await render(
    <template>
      <Reorder.Group
        @axis={{axis}}
        @values={{s.items}}
        @style={{groupStyle}}
        @onReorder={{s.onReorder}}
        style={{groupAttrStyle}}
      >
        {{#each s.shown as |item|}}
          <Reorder.Item
            @value={{item}}
            data-testid={{item}}
            style={{itemAttrStyle}}
            @whileDrag={{whileDrag}}
            @tabIndex={{p.tabIndex}}
            @transition={{p.transition}}
            @initial={{p.initial}}
            @animate={{p.animate}}
            @style={{p.style}}
            @onKeyDown={{p.onKeyDown}}
            @onDragStart={{p.onDragStart}}
            @onDragEnd={{p.onDragEnd}}
          >
            {{item}}
            <input data-testid={{inputId item}} aria-label={{item}} />
          </Reorder.Item>
        {{/each}}
      </Reorder.Group>
    </template>,
  );

  return { state: s, onUpdateValues };
}

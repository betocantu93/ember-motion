// The highlight is a single element with a `@layoutId`, rendered inside
// whichever row is selected, so it glides between rows as you press the arrow
// keys or move the mouse. Rows have `@layout` inside a `popLayout`
// AnimatePresence, so filtering reflows the list as rows fade out.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { fn, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence, createRef, wrap } from 'ember-motion';

interface Command {
  id: string;
  label: string;
  keys: string;
  icon: string;
}

const commands: Command[] = [
  { id: 'new', label: 'New document', keys: 'N', icon: 'M10 4v12M4 10h12' },
  {
    id: 'find',
    label: 'Search files',
    keys: '/',
    icon: 'M9 4a5 5 0 1 0 0 10A5 5 0 0 0 9 4zm4 9 3.5 3.5',
  },
  {
    id: 'theme',
    label: 'Toggle dark mode',
    keys: 'D',
    icon: 'M15.5 11.5A6 6 0 0 1 8.5 4.5a6 6 0 1 0 7 7z',
  },
  {
    id: 'invite',
    label: 'Invite a teammate',
    keys: 'I',
    icon: 'M8 10a3 3 0 1 0 0-6 3 3 0 0 0 0 6zm-5 6c0-2.5 2-4 5-4s5 1.5 5 4M15 6v5m-2.5-2.5h5',
  },
  {
    id: 'deploy',
    label: 'Deploy to production',
    keys: '⇧D',
    icon: 'M10 16V5m0 0L5.5 9.5M10 5l4.5 4.5',
  },
  {
    id: 'export',
    label: 'Export as PDF',
    keys: 'E',
    icon: 'M10 4v8m0 0-3-3m3 3 3-3M4.5 15.5h11',
  },
];

const spring = { type: 'spring', visualDuration: 0.25, bounce: 0.2 };

export default class CommandPalette extends Component {
  @tracked isOpen = true;
  @tracked query = '';
  @tracked selectedId = 'theme';
  @tracked lastRun = '';
  input = createRef<HTMLInputElement>();

  get results() {
    const query = this.query.trim().toLowerCase();
    return commands.filter((command) =>
      command.label.toLowerCase().includes(query),
    );
  }

  // Fall back to the first result when the selected row has been filtered out.
  get selected() {
    return (
      this.results.find((command) => command.id === this.selectedId) ??
      this.results[0]
    );
  }

  isSelected = (command: Command) => command === this.selected;
  select = (command: Command) => (this.selectedId = command.id);
  search = (event: Event) =>
    (this.query = (event.target as HTMLInputElement).value);
  close = () => (this.isOpen = false);

  open = () => {
    this.isOpen = true;
    this.query = '';
    requestAnimationFrame(() =>
      this.input.current?.focus({ preventScroll: true }),
    );
  };

  run = (command: Command | undefined) => {
    if (!command) return;
    this.lastRun = command.label;
    this.close();
  };

  onKey = (event: KeyboardEvent) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
    if (step && this.selected) {
      event.preventDefault();
      const index = this.results.indexOf(this.selected) + step;
      this.select(this.results[wrap(0, this.results.length, index)]!);
    } else if (event.key === 'Enter') {
      this.run(this.selected);
    } else if (event.key === 'Escape') {
      this.close();
    }
  };

  <template>
    <div class="ex-palette">
      <div class="launcher">
        <button type="button" class="btn primary" {{on "click" this.open}}>Open
          command palette</button>
        {{#if this.lastRun}}<small>Ran “{{this.lastRun}}”</small>{{/if}}
      </div>

      <AnimatePresence @initial={{false}}>
        {{#if this.isOpen}}
          <motion.button
            type="button"
            class="scrim"
            aria-label="Close palette"
            @initial={{hash opacity=0}}
            @animate={{hash opacity=1}}
            @exit={{hash opacity=0}}
            {{on "click" this.close}}
          />
        {{/if}}
        {{#if this.isOpen}}
          <motion.div
            class="palette"
            role="dialog"
            aria-label="Command palette"
            @initial={{hash opacity=0 scale=0.92 y=-16}}
            @animate={{hash opacity=1 scale=1 y=0}}
            @exit={{hash
              opacity=0
              scale=0.96
              y=-8
              transition=(hash duration=0.12)
            }}
            @transition={{hash type="spring" visualDuration=0.3 bounce=0.3}}
          >
            <input
              type="text"
              placeholder="Type a command…"
              aria-label="Search commands"
              value={{this.query}}
              {{this.input}}
              {{on "input" this.search}}
              {{on "keydown" this.onKey}}
            />
            <ul>
              <AnimatePresence @mode="popLayout" @initial={{false}}>
                {{#each this.results key="id" as |command|}}
                  <motion.li
                    class={{if (this.isSelected command) "selected"}}
                    @layout={{true}}
                    @initial={{hash opacity=0 scale=0.96}}
                    @animate={{hash opacity=1 scale=1}}
                    @exit={{hash opacity=0 scale=0.96}}
                    @transition={{spring}}
                    {{on "mousemove" (fn this.select command)}}
                    {{on "click" (fn this.run command)}}
                  >
                    {{#if (this.isSelected command)}}
                      <motion.i
                        class="highlight"
                        @layoutId="palette-highlight"
                        @style={{hash borderRadius=10}}
                        @transition={{spring}}
                      />
                    {{/if}}
                    <svg viewBox="0 0 20 20" aria-hidden="true"><path
                        d={{command.icon}}
                      /></svg>
                    <span>{{command.label}}</span>
                    <kbd>{{command.keys}}</kbd>
                  </motion.li>
                {{/each}}
              </AnimatePresence>
            </ul>
            {{#unless this.results.length}}<p class="empty">Nothing matches “{{this.query}}”.</p>{{/unless}}
            <footer><kbd>↑</kbd><kbd>↓</kbd>
              navigate
              <kbd>↵</kbd>
              run
              <kbd>esc</kbd>
              close</footer>
          </motion.div>
        {{/if}}
      </AnimatePresence>

      <style>
        .ex-palette {
          position: relative;
          width: 100%;
          height: 400px;
          display: grid;
          place-items: center;
        }
        .ex-palette .launcher {
          display: flex;
          flex-direction: column;
          align-items: center;
          gap: 10px;
        }
        .ex-palette .launcher small {
          color: var(--vp-c-text-2);
          font-size: 13px;
        }
        .ex-palette .scrim {
          position: absolute;
          inset: -40px;
          border: 0;
          padding: 0;
          cursor: default;
          background: color-mix(in srgb, var(--demo-stage-bg) 75%, transparent);
          backdrop-filter: blur(4px);
        }
        .ex-palette .palette {
          box-sizing: border-box;
          position: absolute;
          top: 10px;
          left: 0;
          right: 0;
          margin: 0 auto;
          width: min(100%, 420px);
          border-radius: 18px;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          overflow: hidden;
          box-shadow:
            var(--em-shadow),
            0 30px 60px -30px rgba(60, 20, 0, 0.5);
        }
        .ex-palette input {
          box-sizing: border-box;
          width: 100%;
          height: 50px;
          padding: 0 18px;
          border: 0;
          outline: 0;
          border-bottom: 1px solid var(--vp-c-divider);
          background: none;
          color: var(--vp-c-text-1);
          font: 500 15px/1 var(--vp-font-family-base);
        }
        .ex-palette ul {
          list-style: none;
          margin: 0;
          padding: 6px;
          position: relative;
          height: 252px;
          box-sizing: border-box;
        }
        .ex-palette li {
          position: relative;
          display: flex;
          align-items: center;
          gap: 12px;
          height: 40px;
          margin: 0;
          padding: 0 12px;
          font-size: 14px;
          font-weight: 550;
          color: var(--vp-c-text-2);
          cursor: pointer;
          transition: color 0.2s;
        }
        .ex-palette li.selected {
          color: var(--vp-c-text-1);
        }
        .ex-palette li > :not(.highlight) {
          position: relative;
        }
        .ex-palette li span {
          flex: 1;
        }
        .ex-palette .highlight {
          position: absolute;
          inset: 0;
          background: var(--vp-c-brand-soft);
          box-shadow: 0 0 0 1px rgba(var(--em-glow), 0.3) inset;
        }
        .ex-palette svg {
          width: 18px;
          height: 18px;
          fill: none;
          stroke: currentColor;
          stroke-width: 1.7;
          stroke-linecap: round;
          stroke-linejoin: round;
        }
        .ex-palette li.selected svg {
          stroke: var(--vp-c-brand-1);
        }
        .ex-palette kbd {
          min-width: 12px;
          padding: 2px 6px;
          border-radius: 6px;
          text-align: center;
          font: 600 11px/1.5 var(--vp-font-family-base);
          color: var(--vp-c-text-2);
          background: var(--vp-c-default-soft);
          border: 1px solid var(--vp-c-divider);
        }
        .ex-palette .empty {
          position: absolute;
          top: 150px;
          left: 0;
          right: 0;
          margin: 0;
          text-align: center;
          color: var(--vp-c-text-3);
          font-size: 13.5px;
        }
        .ex-palette footer {
          display: flex;
          align-items: center;
          gap: 6px;
          padding: 9px 14px;
          border-top: 1px solid var(--vp-c-divider);
          font-size: 12px;
          color: var(--vp-c-text-3);
        }
        .ex-palette footer kbd:not(:first-child):not(:nth-child(2)) {
          margin-left: 8px;
        }
      </style>
    </div>
  </template>
}

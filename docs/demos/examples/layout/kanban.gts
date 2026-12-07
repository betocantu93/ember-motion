// A task is rendered by whichever column owns it. Change its status and the
// old element is destroyed while a new one appears in another column; a shared
// `@layoutId` makes that look like one card flying across. Drag a card onto a
// column, or use its arrows.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { concat, fn, get, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion } from 'ember-motion';

const columns = ['todo', 'doing', 'done'] as const;
type Status = (typeof columns)[number];
const titles: Record<Status, string> = {
  todo: 'To do',
  doing: 'In progress',
  done: 'Done',
};

interface Task {
  id: number;
  title: string;
  tag: string;
  status: Status;
}

const spring = { type: 'spring', visualDuration: 0.4, bounce: 0.22 };

export default class Kanban extends Component {
  @tracked tasks: Task[] = [
    {
      id: 1,
      title: 'Sketch the onboarding flow',
      tag: 'Design',
      status: 'todo',
    },
    {
      id: 2,
      title: 'Spring presets for buttons',
      tag: 'Motion',
      status: 'todo',
    },
    { id: 3, title: 'Write the launch post', tag: 'Words', status: 'todo' },
    { id: 4, title: 'Dark mode polish', tag: 'Design', status: 'doing' },
    { id: 5, title: 'Fix the flaky test', tag: 'Code', status: 'doing' },
    { id: 6, title: 'Ship the beta', tag: 'Code', status: 'done' },
  ];

  inColumn = (status: Status) =>
    this.tasks.filter((task) => task.status === status);
  title = (status: Status) => titles[status];
  isFirst = (task: Task) => task.status === columns[0];
  isLast = (task: Task) => task.status === columns[columns.length - 1];

  // Moved tasks go to the end of the array, so they land at the bottom of the column.
  move = (task: Task, status: Status) => {
    if (status === task.status) return;
    this.tasks = [...this.tasks.filter((t) => t !== task), { ...task, status }];
  };

  shift = (task: Task, by: number) =>
    this.move(task, columns[columns.indexOf(task.status) + by]!);

  dropped = (task: Task, event: PointerEvent) => {
    const column = document
      .elementsFromPoint(event.clientX, event.clientY)
      .find((element) => element.matches('.ex-kanban .column')) as
      HTMLElement | undefined;
    if (column) this.move(task, column.dataset['status'] as Status);
  };

  <template>
    <div class="ex-kanban">
      {{#each columns as |status|}}
        <section class="column {{status}}" data-status={{status}}>
          <h4><i />{{this.title status}}
            <span>{{get (this.inColumn status) "length"}}</span></h4>
          <ul>
            {{#each (this.inColumn status) key="id" as |task|}}
              <motion.li
                class="task"
                @layoutId={{concat "task-" task.id}}
                @style={{hash borderRadius=14}}
                @transition={{spring}}
                @drag={{true}}
                @dragSnapToOrigin={{true}}
                @whileDrag={{hash
                  scale=1.05
                  rotate=3
                  zIndex=5
                  cursor="grabbing"
                }}
                @onDragEnd={{fn this.dropped task}}
              >
                <span class="title">{{task.title}}</span>
                <span class="meta">
                  <em>{{task.tag}}</em>
                  <button
                    type="button"
                    aria-label="Move back"
                    disabled={{this.isFirst task}}
                    {{on "click" (fn this.shift task -1)}}
                  >‹</button>
                  <button
                    type="button"
                    aria-label="Move forward"
                    disabled={{this.isLast task}}
                    {{on "click" (fn this.shift task 1)}}
                  >›</button>
                </span>
              </motion.li>
            {{/each}}
          </ul>
        </section>
      {{/each}}

      <style>
        .ex-kanban {
          width: 100%;
          max-width: 620px;
          height: 400px;
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 12px;
        }
        .ex-kanban .column {
          padding: 12px 10px;
          border-radius: 18px;
          background: var(--vp-c-default-soft);
          border: 1px solid var(--vp-c-divider);
        }
        .ex-kanban .todo {
          --accent: #ffb224;
        }
        .ex-kanban .doing {
          --accent: #ff5a1f;
        }
        .ex-kanban .done {
          --accent: #22c55e;
        }
        .ex-kanban h4 {
          display: flex;
          align-items: center;
          gap: 8px;
          margin: 0 4px 10px;
          padding: 0;
          border: 0;
          font-size: 13px;
          font-weight: 650;
          color: var(--vp-c-text-1);
        }
        .ex-kanban h4 i {
          width: 8px;
          height: 8px;
          border-radius: 3px;
          background: var(--accent);
        }
        .ex-kanban h4 span {
          margin-left: auto;
          font-size: 12px;
          font-weight: 600;
          color: var(--vp-c-text-3);
        }
        .ex-kanban ul {
          list-style: none;
          margin: 0;
          padding: 0;
          display: flex;
          flex-direction: column;
          gap: 8px;
        }
        .ex-kanban .task {
          position: relative;
          margin: 0;
          padding: 10px 10px 8px 12px;
          display: flex;
          flex-direction: column;
          gap: 8px;
          background: var(--demo-surface);
          border: 1px solid var(--vp-c-divider);
          box-shadow: 0 1px 2px rgba(60, 30, 10, 0.08);
          cursor: grab;
          user-select: none;
          touch-action: none;
        }
        .ex-kanban .title {
          font-size: 13px;
          font-weight: 600;
          line-height: 1.35;
          color: var(--vp-c-text-1);
        }
        .ex-kanban .meta {
          display: flex;
          align-items: center;
          gap: 4px;
        }
        .ex-kanban em {
          margin-right: auto;
          padding: 1px 8px;
          border-radius: 999px;
          font-style: normal;
          font-size: 11px;
          font-weight: 600;
          color: var(--vp-c-brand-1);
          background: var(--vp-c-brand-soft);
        }
        .ex-kanban button {
          width: 24px;
          height: 24px;
          padding: 0 0 2px;
          border-radius: 7px;
          border: 1px solid var(--vp-c-divider);
          background: none;
          color: var(--vp-c-text-2);
          font-size: 15px;
          line-height: 1;
          cursor: pointer;
        }
        .ex-kanban button:hover:not(:disabled) {
          color: var(--vp-c-brand-1);
          border-color: var(--vp-c-brand-1);
        }
        .ex-kanban button:disabled {
          opacity: 0.35;
          cursor: default;
        }
      </style>
    </div>
  </template>
}

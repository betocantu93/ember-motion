// Drag to trash. @onDrag hit-tests the pointer against the bin, which lifts
// its lid while a file hovers over it. Dropping there removes the file, and
// AnimatePresence shrinks it into the bin; anywhere else it springs home.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import {
  motion,
  animate,
  AnimatePresence,
  createRef,
  useMotionValue,
} from 'ember-motion';

interface File {
  name: string;
  kind: string;
  color: string;
}

const files: File[] = [
  { name: 'notes', kind: 'txt', color: '#ffb224' },
  { name: 'sunset', kind: 'png', color: '#ff5a1f' },
  { name: 'budget', kind: 'csv', color: '#12a150' },
  { name: 'demo', kind: 'mov', color: '#ff2e63' },
];

const home = { type: 'spring', stiffness: 420, damping: 24 } as const;

interface FileIconSignature {
  Args: {
    file: File;
    isOver: (event: PointerEvent) => boolean;
    isOverBin: boolean;
    onHover: (isOver: boolean) => void;
    onTrash: (file: File) => void;
  };
}

class FileIcon extends Component<FileIconSignature> {
  x = useMotionValue(0);
  y = useMotionValue(0);

  // While it's held: lifted, or shrunk to fit when it's over the bin.
  get held() {
    return this.args.isOverBin
      ? { scale: 0.6, rotate: 12, zIndex: 2 }
      : { scale: 1.12, rotate: -6, zIndex: 2 };
  }

  hover = (event: PointerEvent) => this.args.onHover(this.args.isOver(event));

  drop = (event: PointerEvent) => {
    this.args.onHover(false);
    if (this.args.isOver(event)) {
      this.args.onTrash(this.args.file);
    } else {
      animate(this.x, 0, home);
      animate(this.y, 0, home);
    }
  };

  <template>
    <motion.li
      class="file"
      @drag={{true}}
      @dragMomentum={{false}}
      @onDrag={{this.hover}}
      @onDragEnd={{this.drop}}
      @style={{hash x=this.x y=this.y}}
      @initial={{hash scale=0 opacity=0}}
      @animate={{hash scale=1 opacity=1}}
      @exit={{hash
        scale=0
        opacity=0
        rotate=50
        transition=(hash duration=0.25 ease="easeIn")
      }}
      @whileHover={{hash scale=1.06}}
      @whileDrag={{this.held}}
      @layout="position"
      @transition={{hash type="spring" stiffness=400 damping=22}}
    >
      <span class="sheet" style="--tint: {{@file.color}}"><b
        >{{@file.kind}}</b></span>
      <span class="name">{{@file.name}}.{{@file.kind}}</span>
    </motion.li>
  </template>
}

export default class DragToTrash extends Component {
  bin = createRef();
  @tracked files = files;
  @tracked isOpen = false;
  @tracked count = 0;

  get isEmpty() {
    return this.files.length === 0;
  }

  // Is the pointer over the bin, with a little slack around it?
  isOverBin = (event: PointerEvent) => {
    const box = this.bin.current!.getBoundingClientRect();
    const slack = 12;
    return (
      event.clientX > box.left - slack &&
      event.clientX < box.right + slack &&
      event.clientY > box.top - slack &&
      event.clientY < box.bottom + slack
    );
  };

  setOpen = (isOpen: boolean) => {
    if (isOpen !== this.isOpen) this.isOpen = isOpen;
  };

  trash = (file: File) => {
    this.files = this.files.filter((other) => other !== file);
    this.count++;
    animate(
      this.bin.current!,
      { scale: [1, 1.25, 0.94, 1] },
      { duration: 0.45 },
    );
  };

  restore = () => {
    this.files = files;
    this.count = 0;
  };

  <template>
    <div class="ex-trash">
      <ul class="files">
        <AnimatePresence>
          {{#each this.files key="name" as |file|}}
            <FileIcon
              @file={{file}}
              @isOver={{this.isOverBin}}
              @isOverBin={{this.isOpen}}
              @onHover={{this.setOpen}}
              @onTrash={{this.trash}}
            />
          {{/each}}
        </AnimatePresence>
        {{#if this.isEmpty}}
          <motion.li
            class="empty"
            @initial={{hash opacity=0 y=8}}
            @animate={{hash opacity=1 y=0}}
          >
            All clean.
            <button type="button" class="btn" {{on "click" this.restore}}>Put
              them back</button>
          </motion.li>
        {{/if}}
      </ul>

      <div
        class="bin {{if this.isOpen 'open'}}"
        role="img"
        aria-label="Trash, {{this.count}} items"
        {{this.bin}}
      >
        <motion.span
          class="lid"
          @animate={{hash
            rotate=(if this.isOpen -38 0)
            y=(if this.isOpen -6 0)
          }}
          @transition={{hash type="spring" stiffness=500 damping=16}}
        />
        <span class="can"><i></i><i></i><i></i></span>
        {{#if this.count}}
          <span class="badge">{{this.count}}</span>
        {{/if}}
      </div>
    </div>

    <style>
      .ex-trash {
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 40px;
        width: 100%;
      }
      .ex-trash .files {
        display: flex;
        justify-content: center;
        gap: 22px;
        min-height: 96px;
        margin: 0;
        padding: 0;
        list-style: none;
      }
      .ex-trash .file {
        position: relative;
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 8px;
        margin: 0;
        cursor: grab;
        user-select: none;
        touch-action: none;
      }
      .ex-trash .file:active {
        cursor: grabbing;
      }
      .ex-trash .sheet {
        display: grid;
        place-items: end start;
        box-sizing: border-box;
        width: 60px;
        height: 74px;
        padding: 7px;
        border-radius: 6px 20px 8px 8px;
        background: var(--demo-surface, #fff);
        border: 1px solid var(--vp-c-divider);
        border-top: 5px solid var(--tint);
        box-shadow: 0 10px 20px -12px rgba(60, 30, 10, 0.5);
      }
      :root.dark .ex-trash .sheet {
        background: #2a2421;
      }
      .ex-trash .sheet b {
        padding: 2px 6px;
        border-radius: 5px;
        font-size: 10px;
        letter-spacing: 0.05em;
        text-transform: uppercase;
        color: #fff;
        background: var(--tint);
      }
      .ex-trash .name {
        font-size: 12px;
        font-weight: 550;
        color: var(--vp-c-text-2);
      }
      .ex-trash .empty {
        display: flex;
        align-items: center;
        gap: 12px;
        margin: 0;
        font-size: 13px;
        color: var(--vp-c-text-2);
      }
      .ex-trash .bin {
        position: relative;
        display: flex;
        flex-direction: column;
        align-items: center;
        gap: 3px;
        padding: 20px 44px 16px;
        border-radius: 24px;
        color: var(--vp-c-text-2);
        border: 1.5px dashed var(--vp-c-border);
        transition:
          color 0.2s,
          border-color 0.2s,
          background-color 0.2s;
      }
      .ex-trash .bin.open {
        color: var(--em-flame);
        border-color: currentColor;
        background: rgba(255, 46, 99, 0.08);
      }
      .ex-trash .lid {
        position: relative;
        width: 50px;
        height: 6px;
        border-radius: 3px;
        background: currentColor;
        transform-origin: 4px 100%;
      }
      .ex-trash .lid::before {
        content: "";
        position: absolute;
        left: 50%;
        bottom: 100%;
        width: 16px;
        height: 5px;
        margin-left: -8px;
        border-radius: 4px 4px 0 0;
        border: 3px solid currentColor;
        border-bottom: 0;
        box-sizing: border-box;
      }
      .ex-trash .can {
        display: flex;
        justify-content: center;
        gap: 6px;
        width: 42px;
        height: 46px;
        padding-top: 9px;
        border-radius: 3px 3px 10px 10px;
        border: 3px solid currentColor;
        box-sizing: border-box;
      }
      .ex-trash .can i {
        width: 3px;
        height: 22px;
        border-radius: 2px;
        background: currentColor;
        opacity: 0.55;
      }
      .ex-trash .badge {
        position: absolute;
        top: 8px;
        right: 10px;
        min-width: 20px;
        height: 20px;
        padding: 0 6px;
        border-radius: 10px;
        font: 700 11px/20px var(--vp-font-family-base);
        text-align: center;
        color: #fff;
        background: var(--em-flame);
      }
    </style>
  </template>
}

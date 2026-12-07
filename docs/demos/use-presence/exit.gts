import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { AnimatePresence, animate, usePresence } from 'ember-motion';

interface NoteSignature {
  Args: { onStatus: (status: string) => void };
}

// A plain element (not a motion component) that animates its own exit.
class Note extends Component<NoteSignature> {
  presence = usePresence({
    onExit: async (element) => {
      // Let the current render finish before updating the parent's state.
      await Promise.resolve();
      this.args.onStatus('exiting…');
      await animate(
        element,
        { opacity: 0, scale: 0.6, rotate: -12 },
        { duration: 0.5 },
      );
      this.args.onStatus('removed');
    },
  });

  // Entering is plain animate() too.
  enter = modifier((element: HTMLElement) => {
    animate(
      element,
      { opacity: [0, 1], scale: [0.6, 1] },
      { type: 'spring', bounce: 0.4 },
    );
  });

  <template>
    <div class="card" {{this.presence}} {{this.enter}}>
      <h4>Plain element</h4>
      <p>usePresence holds it on screen until onExit's promise settles.</p>
    </div>
  </template>
}

export default class PresenceExit extends Component {
  @tracked isShown = true;
  @tracked status = 'present';

  toggle = () => {
    this.isShown = !this.isShown;
    if (this.isShown) this.status = 'present';
  };

  setStatus = (status: string) => (this.status = status);

  <template>
    <div class="stage-col">
      <div style="height: 120px; display: grid; place-items: center">
        <AnimatePresence>
          {{#if this.isShown}}
            <Note @onStatus={{this.setStatus}} />
          {{/if}}
        </AnimatePresence>
      </div>
      <div class="stage-row">
        <button type="button" class="btn primary" {{on "click" this.toggle}}>
          {{if this.isShown "Remove" "Add"}}
        </button>
        <span class="pill">{{this.status}}</span>
      </div>
    </div>
  </template>
}

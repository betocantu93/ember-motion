import Component from '@glimmer/component';
import { on } from '@ember/modifier';
import { useAnimate, stagger } from 'ember-motion';

export default class Sequence extends Component {
  // `scope` is a ref: selectors passed to `animate` only match inside it.
  animation = useAnimate(this);
  scope = this.animation[0];
  animate = this.animation[1];

  play = async () => {
    await this.animate([
      ['li', { opacity: 0, x: -24 }, { duration: 0 }],
      [
        'li',
        { opacity: 1, x: 0 },
        { delay: stagger(0.08), type: 'spring', bounce: 0.3 },
      ],
      ['.badge', { scale: [0, 1.2, 1], opacity: 1 }, { at: '-0.1' }],
    ]);
  };

  <template>
    <div class="stage-col" {{this.scope}}>
      <ul class="list">
        <li class="list-item">Unpack the kit</li>
        <li class="list-item">Read the manual</li>
        <li class="list-item">Light the ember</li>
      </ul>
      <div class="stage-row">
        <button type="button" class="btn primary" {{on "click" this.play}}>Play
          sequence</button>
        <span class="pill active badge">Ready</span>
      </div>
    </div>
  </template>
}

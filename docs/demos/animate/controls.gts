import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { on } from '@ember/modifier';
import { modifier } from 'ember-modifier';
import { animate } from 'ember-motion';

type Controls = ReturnType<typeof animate>;

export default class PlaybackControls extends Component {
  @tracked isPlaying = true;
  animation?: Controls;

  // Build a looping sequence once the elements exist, and stop it on teardown.
  sequence = modifier((stage: HTMLElement) => {
    const [a, b, c] = stage.querySelectorAll('.box');
    this.animation = animate(
      [
        [a!, { y: -50 }, { duration: 0.3 }],
        [b!, { y: -50 }, { duration: 0.3, at: '-0.15' }],
        [c!, { y: -50 }, { duration: 0.3, at: '-0.15' }],
        [
          [a!, b!, c!],
          { y: 0, rotate: 90 },
          { duration: 0.5, ease: 'backOut' },
        ],
      ],
      { repeat: Infinity, repeatDelay: 0.4 },
    );
    return () => this.animation?.stop();
  });

  toggle = () => {
    if (this.isPlaying) this.animation?.pause();
    else this.animation?.play();
    this.isPlaying = !this.isPlaying;
  };

  setSpeed = (event: Event) => {
    if (this.animation)
      this.animation.speed = Number((event.target as HTMLSelectElement).value);
  };

  <template>
    <div class="stage-col">
      <div
        class="stage-row"
        style="--demo-gap: 16px; height: 110px; align-items: flex-end"
        {{this.sequence}}
      >
        <div class="box sm"></div>
        <div class="box sm alt"></div>
        <div class="box sm hot"></div>
      </div>
      <div class="stage-row" style="--demo-gap: 10px">
        <button type="button" class="btn primary" {{on "click" this.toggle}}>
          {{if this.isPlaying "Pause" "Play"}}
        </button>
        <select class="btn" aria-label="Speed" {{on "change" this.setSpeed}}>
          <option value="0.25">0.25×</option>
          <option value="1" selected>1×</option>
          <option value="2">2×</option>
        </select>
      </div>
    </div>
  </template>
}

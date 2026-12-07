import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { array, hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, AnimatePresence, wrap } from 'ember-motion';

const colors = ['#ff5a1f', '#ffb224', '#ff2e63', '#8b5cf6'];

export default class Slideshow extends Component {
  @tracked index = 0;
  @tracked direction = 1;

  get color() {
    return colors[this.index];
  }

  paginate = (direction: number) => {
    this.direction = direction;
    this.index = wrap(0, colors.length, this.index + direction);
  };

  next = () => this.paginate(1);
  previous = () => this.paginate(-1);

  // Dynamic variants receive @custom: the direction of travel.
  variants = {
    enter: (direction: number) => ({ x: direction * 120, opacity: 0 }),
    center: { x: 0, opacity: 1 },
    exit: (direction: number) => ({ x: direction * -120, opacity: 0 }),
  };

  <template>
    <div class="stage-row">
      <button type="button" class="btn" {{on "click" this.previous}}>‹</button>
      <div
        style="width: 140px; height: 120px; display: grid; place-items: center"
      >
        <AnimatePresence
          @mode="wait"
          @custom={{this.direction}}
          @initial={{false}}
        >
          {{#each (array this.index) key="@identity" as |i|}}
            <motion.div
              class="box"
              style="background: {{this.color}}"
              @custom={{this.direction}}
              @variants={{this.variants}}
              @initial="enter"
              @animate="center"
              @exit="exit"
              @transition={{hash duration=0.25}}
            >
              <span
                style="color: white; font-weight: 700; font-size: 28px"
              >{{i}}</span>
            </motion.div>
          {{/each}}
        </AnimatePresence>
      </div>
      <button type="button" class="btn" {{on "click" this.next}}>›</button>
    </div>
  </template>
}

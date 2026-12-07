import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useInView } from 'ember-motion';

export default class Indicator extends Component {
  root = createRef();
  box = createRef();
  inView = useInView(this, this.box, { root: this.root, amount: 0.5 });

  <template>
    <div class="stage-col" style="width: min(100%, 360px)">
      <span class="pill {{if this.inView.isInView 'active'}}">
        {{if this.inView.isInView "In view" "Out of view"}}
      </span>
      <div
        class="card"
        style="width: 100%; height: 180px; overflow-y: auto"
        {{this.root}}
      >
        <div
          style="height: 220px; display: grid; place-items: center; opacity: 0.6"
        >Scroll down</div>
        <motion.div
          class="box"
          style="margin: 0 auto 160px"
          {{this.box}}
          @animate={{if
            this.inView.isInView
            (hash scale=1 rotate=0 opacity=1)
            (hash scale=0.6 rotate=-45 opacity=0.3)
          }}
        />
      </div>
    </div>
  </template>
}

import Component from '@glimmer/component';
import { hash } from '@ember/helper';
import { motion, createRef, useScroll } from 'ember-motion';

const paragraphs = [
  'Scroll inside this panel. The bar above it is a motion element whose scaleX is bound straight to scrollYProgress.',
  'Because the value is a motion value, Glimmer never re-renders while you scroll: Motion writes the transform directly.',
  'useScroll takes the component as its owner, so the scroll listener is removed when the component is destroyed.',
  'The container is passed as a ref. Until the ref is attached, the values stay at 0.',
  'scrollYProgress runs from 0 at the top to 1 at the bottom of the scrollable area.',
  'You have reached the end. Scroll back up to watch the bar shrink.',
];

export default class ContainerProgress extends Component {
  container = createRef();
  scroll = useScroll(this, { container: this.container });

  <template>
    <div style="width: min(100%, 360px)">
      <motion.div
        style="height: 6px; border-radius: 3px; background: var(--em-gradient); margin-bottom: 10px"
        @style={{hash scaleX=this.scroll.scrollYProgress originX=0}}
      />
      <div
        class="card"
        style="width: 100%; height: 190px; overflow-y: auto"
        {{this.container}}
      >
        {{#each paragraphs as |text|}}
          <p style="margin: 0 0 14px">{{text}}</p>
        {{/each}}
      </div>
    </div>
  </template>
}

// Spring playground. The ball snaps back with @dragSnapToOrigin, and the
// sliders feed that spring through @dragTransition. The elastic band is a
// plain div whose width and angle are derived from the ball's x and y.
import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { on } from '@ember/modifier';
import { motion, createRef, useMotionValue, useTransform } from 'ember-motion';

export default class SpringPlayground extends Component {
  area = createRef();
  @tracked stiffness = 300;
  @tracked damping = 10;

  x = useMotionValue(0);
  y = useMotionValue(0);
  stretch = useTransform([this.x, this.y], ([x, y]: number[]) =>
    Math.hypot(x!, y!),
  );
  angle = useTransform(
    [this.x, this.y],
    ([x, y]: number[]) => (Math.atan2(y!, x!) * 180) / Math.PI,
  );
  // The band gets thinner the further it is pulled.
  thickness = useTransform(this.stretch, [0, 180], [1, 0.3]);

  setStiffness = (event: Event) =>
    (this.stiffness = Number((event.target as HTMLInputElement).value));
  setDamping = (event: Event) =>
    (this.damping = Number((event.target as HTMLInputElement).value));

  <template>
    <div class="ex-spring">
      <div class="drag-area" {{this.area}}>
        <span class="anchor"></span>
        <motion.div
          class="band"
          @style={{hash
            width=this.stretch
            rotate=this.angle
            scaleY=this.thickness
            originX=0
          }}
        />
        <motion.div
          class="ball"
          role="img"
          aria-label="Draggable ball"
          @drag={{true}}
          @dragConstraints={{this.area}}
          @dragElastic={{0.25}}
          @dragSnapToOrigin={{true}}
          @dragTransition={{hash
            bounceStiffness=this.stiffness
            bounceDamping=this.damping
          }}
          @whileHover={{hash scale=1.08}}
          @whileDrag={{hash scale=0.92}}
          @style={{hash x=this.x y=this.y}}
        />
      </div>

      <div class="knobs">
        <label>
          <span>Stiffness <output>{{this.stiffness}}</output></span>
          <input
            type="range"
            aria-label="Stiffness"
            min="40"
            max="900"
            step="10"
            value={{this.stiffness}}
            {{on "input" this.setStiffness}}
          />
        </label>
        <label>
          <span>Damping <output>{{this.damping}}</output></span>
          <input
            type="range"
            aria-label="Damping"
            min="2"
            max="60"
            step="1"
            value={{this.damping}}
            {{on "input" this.setDamping}}
          />
        </label>
        <p>Pull the ball, let go, then change the spring and try again.</p>
      </div>
    </div>

    <style>
      .ex-spring {
        display: flex;
        flex-wrap: wrap;
        align-items: center;
        justify-content: center;
        gap: 28px;
        width: 100%;
      }
      .ex-spring .drag-area {
        width: 300px;
        height: 240px;
      }
      .ex-spring .anchor,
      .ex-spring .band {
        position: absolute;
        top: 50%;
        left: 50%;
        pointer-events: none;
      }
      .ex-spring .anchor {
        width: 12px;
        height: 12px;
        margin: -6px;
        border-radius: 50%;
        background: var(--vp-c-text-3);
        box-shadow: 0 0 0 5px rgba(var(--em-glow), 0.14);
      }
      .ex-spring .band {
        height: 8px;
        margin-top: -4px;
        border-radius: 4px;
        background: linear-gradient(90deg, var(--vp-c-text-3), var(--em-ember));
      }
      .ex-spring .ball {
        position: relative;
      }
      .ex-spring .knobs {
        display: flex;
        flex-direction: column;
        gap: 16px;
        width: 200px;
      }
      .ex-spring label {
        display: flex;
        flex-direction: column;
        gap: 6px;
        font-size: 13px;
        font-weight: 600;
        color: var(--vp-c-text-1);
      }
      .ex-spring label span {
        display: flex;
        justify-content: space-between;
      }
      .ex-spring output {
        color: var(--vp-c-brand-1);
        font-variant-numeric: tabular-nums;
      }
      .ex-spring input {
        appearance: none;
        width: 100%;
        height: 6px;
        margin: 6px 0;
        border-radius: 3px;
        background: var(--vp-c-default-1);
        cursor: pointer;
      }
      .ex-spring input::-webkit-slider-thumb {
        appearance: none;
        width: 18px;
        height: 18px;
        border-radius: 50%;
        border: 3px solid #fff;
        background: var(--em-ember);
        box-shadow: 0 2px 6px rgba(120, 30, 0, 0.4);
      }
      .ex-spring input::-moz-range-thumb {
        width: 12px;
        height: 12px;
        border-radius: 50%;
        border: 3px solid #fff;
        background: var(--em-ember);
        box-shadow: 0 2px 6px rgba(120, 30, 0, 0.4);
      }
      .ex-spring p {
        margin: 0;
        font-size: 12.5px;
        line-height: 1.5;
        color: var(--vp-c-text-2);
      }
    </style>
  </template>
}

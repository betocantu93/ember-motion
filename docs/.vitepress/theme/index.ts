import type { Theme } from 'vitepress';
import DefaultTheme from 'vitepress/theme';
import Layout from './Layout.vue';
import DemoFrame from './components/DemoFrame.vue';
import EmberDemo from './components/EmberDemo.vue';
import ExampleGallery from './components/ExampleGallery.vue';
import './custom.css';
import './demo.css';

export default {
  extends: DefaultTheme,
  Layout,
  enhanceApp({ app }) {
    app.component('DemoFrame', DemoFrame);
    app.component('EmberDemo', EmberDemo);
    app.component('ExampleGallery', ExampleGallery);
  },
} satisfies Theme;

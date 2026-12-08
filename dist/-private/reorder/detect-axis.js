/**
 * Ported from framer-motion src/components/Reorder/utils/detect-axis.ts
 * (https://github.com/motiondivision/motion), MIT License,
 * Copyright (c) 2018 Framer B.V. Adapted for ember-motion.
 */

const isSeparated = (a, b) => a.max <= b.min || b.max <= a.min;
function detectAxis(layouts) {
  let x = false;
  let y = false;
  for (let i = 0; i < layouts.length; i++) {
    for (let j = i + 1; j < layouts.length; j++) {
      x ||= isSeparated(layouts[i].x, layouts[j].x);
      y ||= isSeparated(layouts[i].y, layouts[j].y);
      if (x && y) return 'xy';
    }
  }
  return x ? 'x' : 'y';
}

export { detectAxis };
//# sourceMappingURL=detect-axis.js.map

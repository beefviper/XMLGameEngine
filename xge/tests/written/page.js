// page.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// Opens a page web-js wrote, with just enough of a browser around it to play
// it a frame at a time: node <game>.js <page.html>.

'use strict';

const fs = require('fs');
const vm = require('vm');

// The page's own names are read by evaluating them: page.at('ball').
function open(file) {
  const html = fs.readFileSync(file, 'utf8');
  const script = html.slice(html.indexOf('<script>') + '<script>'.length, html.indexOf('</script>'));
  const listeners = {};
  const canvas = {
    getContext: () => ({ clearRect() {}, fillRect() {} }),
    requestFullscreen() { page.document.fullscreenElement = canvas; },
  };
  const page = {
    document: {
      fullscreenElement: null,
      querySelector: () => canvas,
      exitFullscreen() { page.document.fullscreenElement = null; },
    },
    addEventListener: (type, listener) => { listeners[type] = listener; },
    requestAnimationFrame() {},
  };
  vm.createContext(page);
  vm.runInContext(script, page, { filename: file });

  return {
    html,
    script,
    at: name => vm.runInContext(name, page),
    key(code, down) {
      let stopped = false;
      listeners[down ? 'keydown' : 'keyup']({ code, preventDefault() { stopped = true; } });
      return stopped;
    },
    blur: () => listeners.blur(),
    frame: seconds => page.frame(seconds),
    isFullscreen: () => page.document.fullscreenElement === canvas,
  };
}

function near(assert, value, wanted, within = 1e-6) {
  assert.ok(Math.abs(value - wanted) <= within, `${value} is not ${wanted}`);
}

module.exports = { open, near };

// page.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// Opens a page web-js wrote, with just enough of a browser around it to play
// it a frame at a time: node <game>.js <page.html>.

'use strict';

const fs = require('fs');
const vm = require('vm');

// Letters half as wide as they are high, their ink all on the line.
const pen = {
  clearRect() {},
  fillRect() {},
  fillText() {},
  beginPath() {},
  arc() {},
  fill() {},
  drawImage() {},
  getImageData: (x, y, width, height) => ({ data: new Uint8ClampedArray(4 * width * height).fill(255) }),
  createImageData: (width, height) => ({ data: new Uint8ClampedArray(4 * width * height) }),
  putImageData() {},
  save() {},
  scale() {},
  translate() {},
  moveTo() {},
  lineTo() {},
  stroke() {},
  rotate() {},
  restore() {},
  getTransform: () => ({ transformPoint: point => point }),
  rect() {},
  clip() {},
  setTransform() {},
  resetTransform() {},
  createRadialGradient: () => ({ addColorStop() {} }),
  size: () => parseInt(pen.font, 10),
  // As the engine's 8 x 8 letters are; the others are about half as wide as high.
  isSquare: () => /pressstart2p/.test(pen.font),
  measureText: words => ({
    width: words.length * pen.size() * (pen.isSquare() ? 1 : 0.5),
    actualBoundingBoxLeft: 0,
    actualBoundingBoxRight: words.length * pen.size() / 2,
    actualBoundingBoxAscent: pen.size() / 2,
    actualBoundingBoxDescent: 0,
  }),
};

// Loudspeakers nobody hears.
class AudioContext {
  currentTime = 0;
  destination = {};
  sampleRate = 8000;
  createOscillator() { return new Knob(); }
  createGain() { return new Knob(); }
  createStereoPanner() { return new Knob(); }
  createBufferSource() { return new Knob(); }
  createBuffer(channels, length) {
    const samples = new Float32Array(length);
    return { getChannelData: () => samples };
  }
}
// The outline of something to be drawn.
class Path2D {
  moveTo() {}
  lineTo() {}
  rect() {}
}
class Knob {
  gain = new Setting();
  frequency = new Setting();
  pan = new Setting();
  connect(to) { return to; }
  start() {}
  stop() {}
}
class Setting {
  value = 0;
  setValueAtTime() {}
  linearRampToValueAtTime() {}
  setValueCurveAtTime(curve) { this.curve = curve; }
  exponentialRampToValueAtTime(value) { if (value <= 0) throw new RangeError('slides to nothing'); }
}

// What the page keeps in the browser, for the next page opened with it.
function browserStorage() {
  const kept = new Map();
  return { getItem: key => kept.get(key) ?? null, setItem: (key, text) => kept.set(key, text) };
}

// The page's own names are read by evaluating them: page.at('ball').
// What `before` says runs before the page's own script, which `changed` may alter.
function open(file, localStorage = browserStorage(), { before = '', changed = script => script } = {}) {
  const html = fs.readFileSync(file, 'utf8');
  const script = changed(html.slice(html.indexOf('<script>') + '<script>'.length, html.indexOf('</script>')));
  const listeners = {};
  const canvas = {
    getContext: () => pen,
    addEventListener: (type, listener) => { (listeners[type] ??= []).push(listener); },
    // shown at half its size
    get clientWidth() { return canvas.width / 2; },
    get clientHeight() { return canvas.height / 2; },
    requestFullscreen() { page.document.fullscreenElement = canvas; },
  };
  const pads = [null, null];
  const over = {}; // where the mouse was last
  const page = {
    AudioContext,
    Path2D,
    Image: class { decode() { return Promise.resolve(); } },
    localStorage,
    performance: { now: () => 0 }, // it has all the time it needs
    navigator: { getGamepads: () => pads },
    document: {
      fonts: Object.assign([], { load: () => Promise.resolve() }),
      fullscreenElement: null,
      querySelector: () => canvas,
      getElementById(id) {
        if (!html.includes(` id="${id}"`)) throw new Error(`no ${id} in the page`);
        return { outerHTML: '', play() {} };
      },
      createElement: () => ({ getContext: () => pen }),
      exitFullscreen() { page.document.fullscreenElement = null; },
    },
    addEventListener: (type, listener) => { (listeners[type] ??= []).push(listener); },
    requestAnimationFrame() {},
  };
  vm.createContext(page);
  vm.runInContext(before, page);
  vm.runInContext(script, page, { filename: file });
  const tell = (type, event) => (listeners[type] ?? []).forEach(listener => listener(event));

  let shifted = false;

  // The names of the sounds played.
  const heard = [];
  const { playSound } = page;
  if (playSound) {
    page.playSound = (name, thing) => {
      heard.push(name);
      playSound(name, thing);
    };
  }

  return {
    html,
    script,
    at: name => vm.runInContext(name, page),
    key(code, down) {
      let stopped = false;
      if (code.startsWith('Shift')) shifted = down;
      tell(down ? 'keydown' : 'keyup', { code, key: keyOf(code, shifted), preventDefault() { stopped = true; } });
      return stopped;
    },
    tap(code) {
      this.key(code, true);
      this.key(code, false);
    },
    // the mouse over a place of the picture, in its own pixels
    point(x, y) { tell('mousemove', Object.assign(over, { offsetX: x / 2, offsetY: y / 2 })); },
    mouse: (button, isDown) => tell(isDown ? 'mousedown' : 'mouseup', { ...over, button }),
    click(button) {
      this.mouse(button, true);
      this.mouse(button, false);
    },
    blur: () => tell('blur'),
    leave: () => tell('pagehide'),
    draw: () => page.draw(),
    // the buttons down on a pad, by the browser's numbers, and its sticks
    pad(index, down, axes = [0, 0, 0, 0]) {
      pads[index] = { axes, buttons: Array.from({ length: 17 }, (_, button) => ({ pressed: down.includes(button) })) };
      page.readPads();
    },
    // the sounds since it was last asked
    takeSounds: () => heard.splice(0),
    frame: seconds => page.frame(seconds),
    isFullscreen: () => page.document.fullscreenElement === canvas,
  };
}

// What the browser calls a key: the letter it types, if it types one.
function keyOf(code, shifted) {
  if (code === 'Space') return ' ';
  const [, letter] = code.match(/^(?:Key|Digit|Numpad)(.)$/) ?? [];
  if (!letter) return code;
  return shifted ? letter : letter.toLowerCase();
}

function near(assert, value, wanted, within = 1e-6) {
  assert.ok(Math.abs(value - wanted) <= within, `${value} is not ${wanted}`);
}

module.exports = { open, near, browserStorage };

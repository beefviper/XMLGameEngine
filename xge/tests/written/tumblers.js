// tumblers.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Tumblers written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, setting, dials, cursor, pegs, answers] = ['status', 'setting', 'dials', 'cursor', 'pegs', 'answers'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const start = () => {
  page.tap('Digit1');
  page.frame(1 / 60);
  page.draw();
};
const lay = (things, hues) => things.forEach((thing, index) => { thing.hue = hues[index]; });
const answerTo = (dialed, hidden) => {
  lay(setting, hidden);
  lay(dials, dialed);
  page.tap('Space');
  return [status.right, status.near];
};

page.draw();
start();
assert.deepStrictEqual([setting.length, dials.length], [4, 4]);
assert.ok(setting.every(({ hue, look }) => Number.isInteger(hue) && hue >= 1 && hue <= 6 && look === 'hidden'));
assert.ok(dials.every(({ look }) => look === 'red'));

// only the dial picked turns, round from the last color to the first
page.tap('KeyW');
page.tap('KeyD');
page.tap('ArrowRight');
page.tap('KeyS');
assert.deepStrictEqual([...dials.map(({ look }) => look)], ['green', 'red', 'orange', 'red']);
assert.deepStrictEqual([cursor.at, cursor.x], [3, dials[2].x]);
page.tap('KeyW');
assert.strictEqual(dials[2].look, 'red');
for (let i = 0; i < 5; ++i) page.tap('KeyA');
assert.deepStrictEqual([cursor.at, cursor.x], [1, dials[0].x]);

// each color answered once, in its place or not
assert.deepStrictEqual(answerTo([1, 2, 3, 4], [4, 3, 2, 1]), [0, 4]);
assert.deepStrictEqual(answerTo([1, 1, 2, 3], [1, 2, 2, 2]), [2, 0]);
assert.deepStrictEqual(answerTo([1, 1, 1, 5], [5, 1, 6, 1]), [1, 2]);
assert.deepStrictEqual(answerTo([6, 6, 6, 6], [1, 2, 3, 4]), [0, 0]);

// a try is copied onto the board, with its two answers beside it
assert.deepStrictEqual([...pegs.filter(({ row }) => row === 3).map(({ column, look }) => `${column} ${look}`)], ['1 red', '2 red', '3 red', '4 magenta']);
assert.deepStrictEqual([...answers.filter(({ row }) => row === 3).map(({ look }) => look)], ['right1', 'near2']);
page.draw();
page.frame(1 / 60);
assert.strictEqual(state(), 'playing');

// the right setting opens the lock
page.takeSounds();
answerTo([3, 1, 4, 1], [3, 1, 4, 1]);
page.frame(1 / 60);
assert.strictEqual(state(), 'opened');
assert.deepStrictEqual([...setting.map(({ look }) => look)], ['cyan', 'red', 'yellow', 'red']);
assert.ok(page.takeSounds().includes('open'));
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');

// and ten wrong ones leave it shut
start();
assert.deepStrictEqual([pegs.length, answers.length, status.tries], [0, 0, 0]);
for (let tries = 1; tries <= 10; ++tries) {
  assert.strictEqual(state(), 'playing');
  answerTo([1, 1, 1, 1], [2, 2, 2, 2]);
  page.frame(1 / 60);
}
assert.strictEqual(state(), 'over');
page.draw();

// doubles.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Doubles written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [tiles, board, status, squares] = ['tiles', 'board', 'status', 'square'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const lay = numbers => {
  tiles.length = 0;
  numbers.forEach((row, down) => row.forEach((value, across) => {
    if (value) page.at('putInCell')(Object.assign(page.at('makeTile')(), { value }), board, across + 1, down + 1);
  }));
};
const laid = () => {
  const rows = [0, 1, 2, 3].map(() => [0, 0, 0, 0]);
  for (const { column, row, value } of tiles) rows[row - 1][column - 1] = value;
  return rows;
};
const total = rows => rows.flat().reduce((sum, value) => sum + value, 0);

page.draw();
page.tap('Digit1');
page.frame(1 / 60);
page.draw();
assert.deepStrictEqual([squares.length, tiles.length], [16, 2]);
assert.ok(tiles.every(({ value }) => value === 2 || value === 4));

// all slide, and two that are equal add up, each only once
lay([[2, 2, 2, 2], [4, 0, 2, 2], [0, 8, 0, 4], [0, 0, 0, 0]]);
page.tap('KeyA');
const after = laid();
assert.deepStrictEqual(after.map(row => row.slice(0, 2)), [[4, 4], [4, 4], [8, 4], after[3].slice(0, 2)]);
assert.strictEqual(status.score, 12);
assert.ok([2, 4].includes(total(after) - 28));
page.draw();

// undone, all is as it was
page.tap('KeyU');
assert.deepStrictEqual(laid(), [[2, 2, 2, 2], [4, 0, 2, 2], [0, 8, 0, 4], [0, 0, 0, 0]]);
assert.strictEqual(status.score, 0);
page.draw();

// a number is in the middle of its square
for (const tile of tiles) {
  assert.ok(Math.abs(tile.x + tile.width / 2 - (40 + 100 * (tile.column - 0.5))) < 0.01);
}

// a key that moves nothing brings no number
lay([[2, 4, 0, 0], [8, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]);
page.tap('ArrowLeft');
assert.strictEqual(tiles.length, 3);

// full, with no two equal side by side, is the end
lay([[0, 512, 1024, 512], [4, 8, 16, 32], [8, 16, 32, 64], [16, 32, 64, 128]]);
page.tap('KeyA');
page.frame(1 / 60);
page.draw();
assert.strictEqual(state(), 'over');
page.tap('Space');
page.tap('Digit1');
page.frame(1 / 60);

// 2048 is won
lay([[1024, 1024, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]);
page.tap('KeyD');
page.frame(1 / 60);
assert.deepStrictEqual([state(), page.at('message').look, status.score], ['over', 'won', 2048]);
page.draw();

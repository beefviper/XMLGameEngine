// minefield.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Minefield written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [squares, mine, guard, cursor, status, message] = ['squares', 'mine', 'guard', 'theCursor', 'status', 'message'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const square = (column, row) => squares.find(each => each.column === column && each.row === row);
const over = (column, row) => page.point(24 + 48 * (column - 0.5), 104 + 48 * (row - 0.5));
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
  page.frame(1 / 60);
};

// puts the mines where the test wants them
const lay = cells => {
  status.laid = 1;
  mine.length = 0;
  for (const [column, row] of cells) page.at('putInCell')(page.at('makeMine')(), page.at('mines'), column, row);
};

page.draw();
assert.strictEqual(state(), 'title');
start();
page.draw();
assert.strictEqual(squares.length, 81);
assert.deepStrictEqual([cursor.column, cursor.row], [5, 5]);

// the first square opened never holds a mine
for (let game = 0; game < 40; ++game) {
  start();
  page.tap('Space');
  assert.strictEqual(new Set(mine.map(each => `${each.column},${each.row}`)).size, 10);
  assert.strictEqual(guard.length, 0);
  assert.strictEqual(square(5, 5).mine, 0);
  assert.strictEqual(square(5, 5).look, `n${square(5, 5).near}`);
}

// a square with none around it opens those around, on up to the numbers
start();
lay([[4, 1], [4, 2], [4, 3], [3, 3], [2, 3], [1, 3], [9, 9]]);
over(1, 1);
assert.deepStrictEqual([cursor.column, cursor.row], [1, 1]);
page.click(0);
assert.deepStrictEqual(squares.filter(each => each.open === 1).length, status.opened);
assert.strictEqual(status.opened, 6);
assert.deepStrictEqual([[1, 1], [2, 1], [3, 1], [1, 2], [2, 2], [3, 2]].map(cell => square(...cell).look), ['n0', 'n0', 'n2', 'n2', 'n3', 'n5']);
page.draw();

// a flag goes on and off, and a flagged square does not open
over(4, 1);
page.click(2);
assert.deepStrictEqual([square(4, 1).look, status.flags], ['flag', 1]);
page.click(0);
page.frame(1 / 60);
assert.deepStrictEqual([square(4, 1).look, state()], ['flag', 'playing']);
page.tap('KeyF');
assert.deepStrictEqual([square(4, 1).look, status.flags], ['closed', 0]);

// the keys walk, and not over the edge
page.tap('KeyW');
page.tap('KeyD');
page.tap('ArrowDown');
page.tap('KeyA');
assert.deepStrictEqual([cursor.column, cursor.row], [4, 2]);

// a mine opened ends the game and shows the others
page.takeSounds();
page.tap('Space');
page.frame(1 / 60);
assert.deepStrictEqual([state(), message.look], ['over', 'lost']);
assert.deepStrictEqual([square(4, 2).look, square(9, 9).look, square(9, 1).look], ['boom', 'mine', 'closed']);
assert.ok(page.takeSounds().includes('boom'));
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');

// all but the mines opened is won
start();
lay([1, 2, 3, 4, 5, 6, 7, 8, 9].map(row => [1, row]).concat([[2, 1]]));
over(9, 9);
page.click(0);
page.frame(1 / 60);
assert.deepStrictEqual([status.opened, state(), message.look], [71, 'over', 'won']);

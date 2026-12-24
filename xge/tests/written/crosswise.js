// crosswise.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What crosswise.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [cursor, reds, blues, winner] = ['theCursor', 'reds', 'blues', 'winner'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
const count = kind => page.at(`boardNow().filter(piece => piece === '${kind}').length`);
// the middle of a hexagon, a column and a row counted from 1: each row half a tile further right
const middle = (column, row) => [144 + 32 * (column - 0.5 + (row - 1) / 2), 148 + 28 * (row - 0.5)];
const put = (column, row) => {
  page.point(1, 1);
  page.point(...middle(column, row));
  page.click(0);
  page.frame(1 / 60);
};
const answered = () => { for (let i = 0; i < 400 && state() === 'playing' && blues.turn; ++i) page.frame(1 / 60); };
page.draw();

// the cells are hexagons, up and down going along the slant
press('Digit2');
assert.strictEqual(state(), 'playing');
const at = () => [cursor.column, cursor.row, cursor.x + cursor.width / 2, cursor.y + cursor.height / 2];
assert.deepStrictEqual(at(), [6, 6, ...middle(6, 6)]);
press('KeyW', 'KeyD');
assert.deepStrictEqual(at(), [7, 5, ...middle(7, 5)]);
page.point(...middle(3, 9).map((at, axis) => at + (axis ? 9 : -10)));
assert.deepStrictEqual([cursor.column, cursor.row], [3, 9]);
page.point(20, 500); // not over the board
assert.deepStrictEqual([cursor.column, cursor.row], [3, 9]);
page.draw();

// a stone in any free cell, in turn
put(3, 9);
put(3, 9);
assert.deepStrictEqual([count('red'), count('blue'), blues.turn], [1, 0, 1]);
put(4, 9);
assert.deepStrictEqual([count('red'), count('blue'), reds.turn], [1, 1, 1]);

// red's chain goes from the top to the bottom, each stone beside the next; blue's, down
// the right side, joins nothing of its own
const chain = [[6, 1], [5, 2], [5, 3], [5, 4], [4, 5], [4, 6], [3, 8], [2, 10], [2, 11]];
chain.forEach(([column, row], stone) => {
  put(column, row);
  put(11, stone + 1);
});
assert.deepStrictEqual([state(), count('red'), count('blue')], ['playing', 10, 10]);
page.draw();
put(4, 7); // beside 4,6 and 3,8
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
page.draw();
press('Space', 'Digit2');
assert.deepStrictEqual([state(), count('red'), count('blue'), reds.turn], ['playing', 0, 0, 1]);
for (let column = 1; column <= 11; ++column) {
  put(column, 1);
  put(column, 6);
}
assert.deepStrictEqual([state(), winner.look], ['over', 'blue']);
press('Space');

// against the computer: it answers near the middle, and finishes a chain it can
press('Digit1');
put(6, 6);
assert.strictEqual(count('blue'), 0);
answered();
assert.deepStrictEqual([count('blue'), reds.turn], [1, 1]);
assert.ok(page.at("fromMiddle(boardNow().indexOf('blue'))") <= 2);
const best = place => page.at(`{
  const board = [];
  for (let column = 1; column <= 11; ++column) {
    if (column !== ${place}) board[cellOf({ column, row: 4 })] = 'blue';
    board[cellOf({ column, row: 9 })] = 'red';
  }
  plan = { board, side: 'blue', weighed: [] };
  plan.unweighed = movesOf(board, 'blue');
  weighMoves();
  const best = plan.weighed.filter(({ value }) => value === highest(plan.weighed)).map(({ move }) => move);
  plan = undefined;
  best.map(cell => [cell % boardColumns + 1, Math.floor(cell / boardColumns) + 1]).join(' ');
}`);
assert.strictEqual(best(1), '1,4 1,5'); // both join
assert.strictEqual(best(7), '7,4');

// moves needed with the other side answering: an empty board, and one with a stone in it
assert.strictEqual(page.at("waysToJoin([], 'red').least"), page.at("waysToJoin([], 'blue').least"));
assert.ok(page.at("chainOf(cells.map(cell => cell === 60 ? 'red' : undefined), 'red')") > 0);

// it wins against stones put anywhere
while (state() === 'playing') {
  put(1 + Math.floor(Math.random() * 11), 1 + Math.floor(Math.random() * 11));
  answered();
}
assert.strictEqual(winner.look, 'blue');
assert.match(page.html, /<title>Crosswise<\/title>/);

// dotsandboxes.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What dotsandboxes.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [score, cursor, reds, blues, winner] = ['score', 'theCursor', 'reds', 'blues', 'winner'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
const at = () => [cursor.column, cursor.row];
const kind = (column, row) => page.at(`boardNow()[cellOf({ column: ${column}, row: ${row} })]`);
const scores = () => [score.red, score.blue, score.open];
// a click on a place: a column and a row of the grid, counted from 1
const draw = (column, row) => {
  page.point(1, 1);
  page.point(180 + 40 * (column - 0.5), 110 + 40 * (row - 0.5));
  page.click(0);
  page.frame(1 / 60);
};
const answered = () => { for (let i = 0; i < 9000 && state() === 'playing' && blues.turn; ++i) page.frame(1 / 60); };
page.draw();

// the cursor goes from place to place, up and down keeping to the column it set out from
press('Digit2');
assert.deepStrictEqual([state(), at()], ['playing', [2, 1]]);
press('KeyA', 'KeyW');
assert.deepStrictEqual(at(), [2, 1]);
press('KeyD', 'KeyD');
assert.deepStrictEqual(at(), [6, 1]);
press('KeyS');
assert.deepStrictEqual(at(), [5, 2]);
press('KeyS');
assert.deepStrictEqual(at(), [6, 3]);
page.point(180 + 40 * 3.1, 110 + 40 * 0.8); // in a box, nearest to the place over it
assert.deepStrictEqual(at(), [4, 1]);

// a line across, or down, in the colour of whoever draws it; not where one is
draw(2, 1);
assert.deepStrictEqual([kind(2, 1), blues.turn], ['redline', 1]);
press('Space');
assert.deepStrictEqual([kind(2, 1), blues.turn], ['redline', 1]);
draw(1, 2);
assert.deepStrictEqual([kind(1, 2), reds.turn], ['blueline', 1]);
assert.deepStrictEqual(['reddown', 'bluedown', 'redacross'].map(list => page.at(list).length), [0, 1, 1]);
page.draw();

// a box closed is that player's, who goes again
draw(2, 3);
draw(3, 2);
assert.deepStrictEqual([kind(2, 2), scores(), blues.turn], ['bluebox', [0, 1, 24], 1]);
draw(4, 1);
assert.strictEqual(reds.turn, 1);
assert.strictEqual(page.at('lastmark.map(cellOf).join()'), '3');
page.draw();

// two at once
draw(4, 3);
draw(6, 1);
draw(6, 3);
draw(7, 2);
assert.strictEqual(reds.turn, 1);
draw(5, 2);
assert.deepStrictEqual([kind(4, 2), kind(6, 2), scores(), reds.turn], ['redbox', 'redbox', [2, 1, 22], 1]);

// to the last box: more of them wins
const free = () => page.at("grid.things.flat().filter(thing => isPlace(thing.kind)).map(({ column, row }) => [column, row])");
while (state() === 'playing') draw(...free()[0]);
assert.strictEqual(score.open, 0);
assert.strictEqual(score.red + score.blue, 25);
assert.strictEqual(winner.look, score.red > score.blue ? 'red' : 'blue');
page.draw();
press('Space');
assert.deepStrictEqual([state(), scores(), free().length], ['title', [0, 0, 25], 60]);

// against the computer: it closes a box left to it and goes on, and never gives one away
// while it need not
press('Digit1');
[[2, 1], [1, 2], [2, 3]].forEach(([column, row]) => page.at(`{
  takeOff(cellOf({ column: ${column}, row: ${row} }));
  putInCell(makeRedacross(), grid, ${column}, ${row});
}`));
draw(8, 9);
assert.strictEqual(blues.turn, 1);
page.frame(1 / 60);
assert.strictEqual(blues.look, 'thinking');
answered();
assert.deepStrictEqual([kind(2, 2), scores(), reds.turn], ['bluebox', [0, 1, 24], 1]);
assert.ok(!page.at('movesOf(boardNow()).some(cell => closedBy(boardNow(), cell).length)'));

// it wins against lines drawn anywhere
while (state() === 'playing') {
  const places = free();
  draw(...places[Math.floor(Math.random() * places.length)]);
  answered();
}
assert.strictEqual(winner.look, 'blue');
assert.match(page.html, /<title>Dots and Boxes<\/title>/);

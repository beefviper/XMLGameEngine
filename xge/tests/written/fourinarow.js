// fourinarow.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What fourinarow.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [match, cursor, yellows, winner] = ['match', 'cursor', 'yellows', 'winner'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
const rows = () => page.at(`{
  const board = Array.from(cells, cell => boardNow()[cell]?.[0] ?? '.').join('');
  board.match(/.{7}/g).filter(row => row !== '.......').join(' ');
}`);
const marked = () => page.at('lastmark.map(({ column, row }) => `${column},${row}`).join(" ")');
// a click over a column, counted from 1
const drop = column => {
  page.point(1, 1);
  page.point(176 + 64 * (column - 0.5), 100);
  page.click(0);
  page.frame(1 / 60);
};
const answered = () => { for (let i = 0; i < 400 && state() === 'playing' && yellows.turn; ++i) page.frame(1 / 60); };
page.draw();

// a disc falls as far as it can, and the last one is marked
press('Digit2');
assert.deepStrictEqual([state(), marked(), cursor.look], ['playing', '', 'red']);
press('Space');
assert.deepStrictEqual([rows(), marked(), cursor.look], ['...r...', '4,6', 'yellow']);
press('KeyS', 'KeyD', 'KeyS');
assert.deepStrictEqual([rows(), marked()], ['...y... ...rr..', '5,6']);
page.draw();

// a full column takes no more, and the turn stays
[4, 4, 4, 4].forEach(drop);
assert.deepStrictEqual([match.made, yellows.turn], [7, 1]);
drop(4);
assert.deepStrictEqual([match.made, yellows.turn], [7, 1]);

// four across win; a new game starts with an empty board and nothing marked
[5, 3, 5, 6].forEach(drop);
assert.strictEqual(state(), 'over');
assert.strictEqual(winner.look, 'red');
page.draw();
press('Space', 'Digit2');
assert.deepStrictEqual([state(), rows(), marked(), match.made], ['playing', '', '', 0]);

// four on a slant, and four down
[1, 2, 2, 3, 3, 4, 3, 4, 4, 7, 4].forEach(drop);
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
press('Space', 'Digit2');
[1, 2, 1, 2, 1, 2, 7, 2].forEach(drop);
assert.deepStrictEqual([state(), winner.look], ['over', 'yellow']);
press('Space');

// against the computer: it stops three in a row, and wins if let
press('Digit1');
drop(1);
assert.strictEqual(match.made, 1);
answered();
assert.strictEqual(match.made, 2);
const best = (...board) => page.at(`{
  plan = { board: [...'${board.join('').padStart(42, '.')}'].map(letter => ({ r: 'red', y: 'yellow' })[letter]), side: 'yellow', weighed: [] };
  plan.unweighed = movesOf(plan.board, 'yellow');
  weighMoves();
  const best = plan.weighed.filter(({ value }) => value === highest(plan.weighed)).map(({ move }) => move % 7 + 1).join();
  plan = undefined;
  best;
}`);
assert.strictEqual(best('y......', 'y.....y', 'rrr...y'), '4');
assert.strictEqual(best('y......', 'y.....r', 'y.....r', 'r.....r'), '1');

// random play against it loses, or once in a while comes to a draw
for (let game = 0; game < 3; ++game) {
  while (state() !== 'title') state() === 'playing' ? (drop(1 + Math.floor(Math.random() * 7)), answered()) : press('Space');
  press('Digit1');
  while (state() === 'playing') {
    drop(1 + Math.floor(Math.random() * 7));
    answered();
  }
  assert.notStrictEqual(winner.look, 'red');
}
assert.match(page.html, /<title>Four in a Row<\/title>/);

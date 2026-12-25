// foxfold.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What foxfold.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [hens, foxes, winner, cursor, fox] = ['hens', 'foxes', 'winner', 'theCursor', 'fox'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click on a point: its column and row, counted from 1
const [left, top, tile] = ['x', 'y', 'tileWidth'].map(side => page.at(`theBoard.${side}`));
const click = (column, row) => {
  page.point(left + tile * (2 * column - 1.5), top + tile * (2 * row - 1.5));
  page.click(0);
  page.frame(1 / 60);
};
const at = (column, row) => page.at(`boardNow()[(${row} - 1) * 2 * boardColumns + (${column} - 1) * 2]`);
const moves = () => page.at(`movemark.map(({ column, row }) => [(column + 1) / 2, (row + 1) / 2].join('.')).sort().join(' ')`);
// a board of its own making: where the fox is, and the hens
const lay = (turn, place, ...others) => {
  page.at(`{
    hen.length = 0;
    putInCell(fox, theBoard, ${2 * place[0] - 1}, ${2 * place[1] - 1});
    ${JSON.stringify(others)}.forEach(([column, row]) => putInCell(makeHen(), theBoard, 2 * column - 1, 2 * row - 1));
    hens.left = hen.length;
    letGo(theCursor);
    theCursor.look = 'free';
    giveTurn(${turn});
  }`);
};
page.draw();

// a hen goes along the lines, but not back
press('Digit2');
assert.deepStrictEqual([page.at('cells.length'), hens.left], [33, 13]);
click(3, 1);
assert.strictEqual(cursor.look, 'free');
click(4, 3);
assert.deepStrictEqual([cursor.look, moves()], ['held', '4.4']);
page.draw();
click(4, 4);
assert.deepStrictEqual([at(4, 4), at(4, 3), foxes.turn], ['hen', undefined, 1]);
lay('hens', [1, 5], [4, 4], [3, 4], [1, 3], [2, 3], [3, 3], [4, 3], [5, 3], [6, 3]);
click(4, 4); // slants where they are drawn
assert.strictEqual(moves(), '3.5 4.5 5.4 5.5');
press('KeyX');
click(3, 4); // and nowhere else
assert.strictEqual(moves(), '2.4 3.5');
press('KeyX');

// the fox goes every way, and jumps the hens
lay('foxes', [4, 4], [4, 3], [5, 4], [6, 4], [1, 3], [2, 3], [7, 3], [3, 1], [4, 1]);
click(4, 4);
assert.strictEqual(moves(), '3.3 3.4 3.5 4.2 4.5 5.3 5.5');
click(4, 2);
assert.deepStrictEqual([at(4, 2), at(4, 3), hens.left, hens.turn], ['fox', undefined, 7, 1]);
page.draw();
lay('foxes', [4, 4], [4, 5], [1, 3], [2, 3], [7, 3], [3, 1], [4, 1], [5, 1]);
click(4, 4);
click(4, 6);
page.frame(1 / 60);
assert.deepStrictEqual([hens.left, state(), winner.look], [6, 'over', 'fox']); // too few
page.draw();

// shut in, it has lost
press('Space', 'Digit2');
assert.strictEqual(hens.left, 13);
lay('foxes', [1, 3], [2, 3], [3, 3], [1, 4], [1, 5], [2, 4], [3, 5], [7, 4], [6, 4]);
page.frame(1 / 60);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'hens']);

// against the computer: its fox takes a hen left open
press('Space', 'Digit1', 'KeyW', 'Space', 'KeyS', 'Space');
assert.strictEqual(foxes.turn, 1);
for (let i = 0; i < 1800 && !hens.turn; ++i) page.frame(1 / 60);
assert.deepStrictEqual([hens.turn, hens.left], [1, 12]);
page.draw();

// it plays both sides
while (state() !== 'title') { page.at('push(states.over)'); page.frame(1 / 60); press('Space'); }
press('Digit0');
const before = [fox.x, fox.y];
let moved = 0;
for (let i = 0; i < 1500; ++i) {
  page.frame(1 / 60);
  if (fox.x !== before[0] || fox.y !== before[1]) ++moved;
}
assert(moved > 0);
assert.match(page.html, /<title>Foxfold<\/title>/);

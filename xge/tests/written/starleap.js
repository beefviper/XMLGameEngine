// starleap.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What starleap.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [reds, greens, winner, cursor] = ['reds', 'greens', 'winner', 'theCursor'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click in a cell of the star: its column and row, counted from 1
const click = (column, row) => {
  const { x, y } = page.at(`middleOf(theBoard, ${column}, ${row})`);
  page.point(x, y);
  page.click(0);
  page.frame(1 / 60);
};

const at = (column, row) => page.at(`boardNow()[${(row - 1)} * boardColumns + ${column - 1}]`);
const marked = kind => page.at(`${kind}.map(({ column, row }) => [column, row].join('.')).sort().join(' ')`);
// a board of its own making: the cells of the red and of the green ones
const lay = (turn, red, green) => {
  const cells = list => JSON.stringify(list);
  page.at(`{
    theBoard.things.forEach(pieces => pieces.length = 0);
    ${cells(red)}.forEach(([column, row]) => putInCell(makeRed(), theBoard, column, row));
    ${cells(green)}.forEach(([column, row]) => putInCell(makeGreen(), theBoard, column, row));
    positions = {};
    letGo(theCursor);
    theCursor.look = 'free';
    giveTurn(${turn});
  }`);
};
page.draw();

// the star is the board, no cell of it beyond
press('Digit2');
assert.deepStrictEqual([page.at('cells.length'), page.at('isCell(theBoard, 1, 1)')], [121, false]);
click(12, 4);
assert.deepStrictEqual([cursor.look, marked('heldmark'), marked('movemark')], ['held', '12.4', '11.5 12.5']);
page.draw();
click(12, 5);
assert.deepStrictEqual([at(12, 5), at(12, 4), greens.turn], ['red', undefined, 1]);
page.draw();

// the cursor stays on it: over nothing it does not move, and a key takes it on over a gap
const { x, y } = page.at('middleOf(theBoard, 5, 17)');
page.point(x, y);
assert.deepStrictEqual([cursor.column, cursor.row], [5, 17]);
page.point(x + 200, y);
assert.deepStrictEqual([cursor.column, cursor.row], [5, 17]);
press('KeyD');
assert.deepStrictEqual([cursor.column, cursor.row], [5, 17]);
press('KeyW');
assert.deepStrictEqual([cursor.column, cursor.row], [5, 16]);

// a run of jumps, each over a marble beside it
lay('reds', [[5, 9], [6, 9], [8, 9]], [[5, 17]]);
click(5, 9);
click(7, 9);
assert.deepStrictEqual([at(7, 9), at(6, 9), reds.turn, cursor.look], ['red', 'red', 1, 'held']);
click(5, 9); // never back where it began
assert.strictEqual(at(7, 9), 'red');
click(9, 9);
click(9, 9);
assert.deepStrictEqual([at(9, 9), greens.turn, cursor.look], ['red', 1, 'free']);

// the far point full, with one of them there, wins
lay('reds', [[5, 13], [6, 14], [7, 14], [8, 14], [5, 15], [6, 15], [7, 15], [5, 16], [6, 16], [5, 17]], [[13, 1]]);
click(5, 13);
click(5, 14);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
page.draw();

// against the computer, that brings its marbles nearer
press('Space', 'Digit1');
click(12, 4);
click(12, 5);
const steps = () => page.at("stepsLeft(boardNow(), 'green').reduce((sum, far) => sum + far, 0)");
const before = steps();
for (let i = 0; i < 900 && !reds.turn; ++i) page.frame(1 / 60);
assert.strictEqual(reds.turn, 1);
assert(steps() < before);
page.draw();
assert.match(page.html, /<title>Starleap<\/title>/);

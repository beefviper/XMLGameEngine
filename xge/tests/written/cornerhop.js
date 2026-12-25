// cornerhop.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What cornerhop.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [reds, greens, winner, cursor] = ['reds', 'greens', 'winner', 'theCursor'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click in a cell: its column and row, counted from 1
const [left, top, wide, high] = ['x', 'y', 'tileWidth', 'tileHeight'].map(side => page.at(`theBoard.${side}`));
const click = (column, row) => {
  page.point(left + wide * (column - 0.5), top + high * (row - 0.5));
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

// a piece goes a cell on, any way
press('Digit2');
click(8, 8); // not its own
assert.strictEqual(cursor.look, 'free');
click(4, 1);
assert.deepStrictEqual([cursor.look, marked('heldmark'), marked('movemark')], ['held', '4.1', '4.2 5.1 5.2']);
page.draw();
click(5, 2);
assert.deepStrictEqual([at(5, 2), at(4, 1), greens.turn], ['red', undefined, 1]);
page.draw();

// or jumps over another, and on, until it is put down where it stands
lay('reds', [[1, 1], [2, 1], [4, 1]], [[8, 8], [5, 2]]);
click(1, 1);
click(3, 1);
assert.deepStrictEqual([at(3, 1), at(2, 1), reds.turn, cursor.look], ['red', 'red', 1, 'held']);
press('KeyX');
assert.strictEqual(cursor.look, 'held');
click(1, 1); // never back where it began
assert.strictEqual(at(3, 1), 'red');
click(5, 1);
click(5, 1);
assert.deepStrictEqual([at(5, 1), greens.turn, cursor.look], ['red', 1, 'free']);

// the far corner full, with one of them there, wins
const far = page.at('goals.red.map(cell => [cell % boardColumns + 1, Math.floor(cell / boardColumns) + 1])').map(([column, row]) => [column, row]);
const [last, ...others] = far.sort((one, two) => one[0] + one[1] - two[0] - two[1]);
lay('reds', [[last[0] - 1, last[1]], ...others], [[1, 8]]);
click(last[0] - 1, last[1]);
click(...last);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
page.draw();

// against the computer, that brings its pieces nearer
press('Space', 'Digit1');
click(4, 1);
click(5, 1);
const steps = () => page.at("stepsLeft(boardNow(), 'green').reduce((sum, far) => sum + far, 0)");
const before = steps();
for (let i = 0; i < 900 && !reds.turn; ++i) page.frame(1 / 60);
assert.strictEqual(reds.turn, 1);
assert(steps() < before);
page.draw();
assert.match(page.html, /<title>Cornerhop<\/title>/);

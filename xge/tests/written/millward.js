// millward.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What millward.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [reds, blues, winner, cursor, prompt] = ['reds', 'blues', 'winner', 'theCursor', 'thePrompt'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click in a cell: its column and row, counted from 1
const [left, top, wide, high] = ['x', 'y', 'tileWidth', 'tileHeight'].map(side => page.at(`theBoard.${side}`));
const click = (column, row) => {
  page.point(left + wide * (column - 0.5), top + high * (row - 0.5));
  page.click(0);
  page.frame(1 / 60);
};

const at = (column, row) => page.at(`boardNow()[${(row - 1)} * boardColumns + ${column - 1}]`);
const count = side => page.at(`cells.filter(cell => boardNow()[cell] === '${side}').length`);
const moves = () => page.at(`movemark.length`);
// a board of its own making: the points of the red and the blue stones, none left to put
const lay = (turn, red, blue) => {
  page.at(`{
    theBoard.things.forEach(pieces => pieces.length = 0);
    ${JSON.stringify(red)}.forEach(([column, row]) => putInCell(makeRed(), theBoard, column, row));
    ${JSON.stringify(blue)}.forEach(([column, row]) => putInCell(makeBlue(), theBoard, column, row));
    reds.supply = blues.supply = 0;
    reds.lost = blues.lost = 0;
    positions = {};
    letGo(theCursor);
    theCursor.look = 'free';
    giveTurn(${turn});
  }`);
};
page.draw();

// stones are put in turn, on points that are free
press('Digit2');
click(1, 1);
assert.deepStrictEqual([at(1, 1), reds.supply, blues.turn], ['red', 8, 1]);
click(1, 1);
assert.deepStrictEqual([count('blue'), blues.supply], [0, 9]);
click(3, 3);
click(7, 1);
click(7, 3);
page.draw();

// three along a line, and one of the other's is taken; not one of its own
click(13, 1);
page.frame(1 / 60);
assert.deepStrictEqual([cursor.look, prompt.look, reds.turn], ['taking', 'take', 1]);
page.draw();
click(1, 1);
click(1, 13);
assert.deepStrictEqual([count('red'), count('blue'), reds.turn], [3, 2, 1]);
click(3, 3);
assert.deepStrictEqual([count('blue'), blues.lost, blues.turn, cursor.look], [1, 1, 1, 'putting']);

// with all of them put, they go along the lines
lay('reds', [[1, 1], [7, 3], [1, 13], [13, 13]], [[13, 1], [3, 3], [5, 5]]);
click(1, 1);
assert.deepStrictEqual([cursor.look, moves()], ['held', 2]);
page.draw();
click(3, 3);
assert.strictEqual(reds.turn, 1);
click(1, 7);
assert.deepStrictEqual([at(1, 7), at(1, 1), blues.turn], ['red', undefined, 1]);

// with three left, one goes anywhere, but not back where it stood
click(5, 5);
assert.strictEqual(moves(), 24 - 7);
click(5, 5);
assert.strictEqual(blues.turn, 1);
click(13, 7);
assert.deepStrictEqual([at(13, 7), reds.turn], ['blue', 1]);

// a stone in a line is spared while another stands in none
lay('reds', [[1, 1], [7, 1], [13, 7], [1, 13]], [[5, 5], [7, 5], [9, 5], [3, 3]]);
click(13, 7);
click(13, 1);
click(5, 5);
assert.deepStrictEqual([count('blue'), reds.turn], [4, 1]);
click(3, 3);
assert.deepStrictEqual([count('blue'), blues.turn], [3, 1]);

// two left are too few
lay('reds', [[1, 1], [7, 1], [13, 7], [1, 13]], [[5, 5], [7, 11], [3, 3]]);
blues.lost = 6;
click(13, 7);
click(13, 1);
click(3, 3);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
page.draw();

// against the computer: it closes a line, takes, and has won
press('Space', 'Digit1');
assert.deepStrictEqual([reds.supply, blues.supply, count('red'), blues.lost, cursor.look], [9, 9, 0, 0, 'putting']);
lay('reds', [[1, 1], [13, 13], [7, 13]], [[5, 5], [7, 5], [9, 7], [3, 3]]);
reds.lost = 6;
click(1, 1);
click(1, 7);
press('KeyW');
for (let i = 0; i < 900 && state() === 'playing' && !reds.turn; ++i) page.frame(1 / 60);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'blue']);

// it plays both sides
while (state() !== 'title') { page.at('push(states.over)'); page.frame(1 / 60); press('Space'); }
press('Digit0');
for (let i = 0; i < 6000 && reds.supply + blues.supply; ++i) page.frame(1 / 60);
assert.deepStrictEqual([reds.supply, blues.supply], [0, 0]);
page.draw();
assert.match(page.html, /<title>Millward<\/title>/);

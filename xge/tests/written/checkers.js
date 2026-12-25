// checkers.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What checkers.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [reds, whites, winner, cursor, options] = ['reds', 'whites', 'winner', 'theCursor', 'options'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click in a cell: its column and row, counted from 1
const [left, top, wide, high] = ['x', 'y', 'tileWidth', 'tileHeight'].map(side => page.at(`theBoard.${side}`));
const click = (column, row) => {
  page.point(left + wide * (column - 0.5), top + high * (row - 0.5));
  page.click(0);
  page.frame(1 / 60);
};

const board = () => page.at('Array.from({ length: 64 }, (_, cell) => boardNow()[cell]).map(kind => !kind ? "." : kind.includes("king") ? kind[0].toUpperCase() : kind[0]).join("")').match(/.{8}/g);
const marked = kind => page.at(`${kind}.map(cellOf).sort((one, two) => one - two).join()`);
// a board of its own making: r and w men, R and W kings
const lay = (turn, ...rows) => {
  page.at(`{
    theBoard.things.forEach(pieces => pieces.length = 0);
    [...'${rows.join('')}'].forEach((letter, cell) => {
      if (letter === '.') return;
      const piece = /r/i.test(letter) ? makeRed() : makeWhite();
      if (/[RW]/.test(letter)) piece.look = 'king';
      putOnBoard(piece, theBoard, cell);
    });
    positions = {};
    letGo(theCursor);
    theCursor.look = 'free';
    giveTurn(${turn});
  }`);
};
page.draw();

press('Digit2');
assert.strictEqual(options.jumper, 0);
assert.strictEqual(state(), 'playing');
assert.strictEqual(board()[5], 'r.r.r.r.');

// only a piece that can go somewhere is taken up, and a man only goes on
click(2, 7);
assert.strictEqual(cursor.look, 'free');
click(3, 6);
assert.strictEqual(cursor.look, 'held');
assert.deepStrictEqual([marked('heldmark'), marked('movemark')], ['42', '33,35']);
page.draw();
click(3, 5);
click(4, 7);
assert.strictEqual(reds.turn, 1);
click(4, 5);
assert.deepStrictEqual([board()[4], board()[5], whites.turn, marked('lastmark')], ['...r....', 'r...r.r.', 1, '35,42']);

// put back, by the right button or with X
click(2, 3);
page.click(2);
page.frame(1 / 60);
assert.deepStrictEqual([cursor.look, whites.turn], ['free', 1]);

// what can jump must, on and on while it can, and takes what it jumps over
lay('reds', '........', '..w.....', '........', '....w...', '...r....', '........', '........', 'r.......');
click(1, 8);
assert.strictEqual(cursor.look, 'free');
click(4, 5);
click(6, 3);
assert.deepStrictEqual([board()[2], board()[3], whites.turn], ['.....r..', '........', 1]);
lay('reds', '........', '........', '...w....', '........', '...w....', '..r.....', '........', '........', '');
click(3, 6);
click(5, 4);
assert.deepStrictEqual([board()[3], reds.turn, cursor.look], ['....r...', 1, 'held']); // it goes on
press('KeyX');
assert.strictEqual(cursor.look, 'held');
page.at("putOnBoard(makeWhite(), theBoard, 7)");
click(3, 2);
assert.deepStrictEqual([board().join('').replace(/\./g, ''), whites.turn], ['wr', 1]);

// on the far row it is a king, that goes back too, and its jump ends there
lay('reds', '.......w', '..w.w...', '.r......', '........', '........', '........', '........', '........');
click(2, 3);
click(4, 1);
assert.deepStrictEqual([board()[0], board()[1], whites.turn], ['...R...w', '....w...', 1]);
lay('reds', '...R...w', '........', '........', '........', '........', '........', '........', '........');
click(4, 1);
click(5, 2);
assert.strictEqual(board()[1], '....R...');
page.draw();

// who cannot go has lost
lay('whites', '........', '........', '........', '........', '........', '........', '.r......', 'w.r.....');
page.frame(1 / 60);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'red']);
page.draw();

// three times the same, and it is drawn
press('Space', 'Digit2');
assert.strictEqual(board()[0], '.w.w.w.w');
lay('reds', '.R......', '........', '........', '........', '........', '........', '........', '......W.');
for (let i = 0; i < 3 && state() === 'playing'; ++i) {
  for (const way of [[2, 1, 3, 2], [7, 8, 6, 7], [3, 2, 2, 1], [6, 7, 7, 8]]) {
    click(way[0], way[1]);
    click(way[2], way[3]);
  }
}
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'draw']);

// against the computer: it plays white, and takes what it can
press('Space', 'Digit1');
lay('reds', '........', '..w.....', '........', '........', '...r....', '........', '........', '........');
click(4, 5);
click(5, 4);
press('KeyW');
for (let i = 0; i < 600 && !reds.turn; ++i) page.frame(1 / 60);
assert.strictEqual(reds.turn, 1);
assert.match(board()[2], /w/);

// it plays both sides to the end
while (state() !== 'title') { page.at('push(states.over)'); page.frame(1 / 60); press('Space'); }
press('Digit0');
for (let i = 0; i < 200000 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();
assert.match(page.html, /<title>Checkers<\/title>/);

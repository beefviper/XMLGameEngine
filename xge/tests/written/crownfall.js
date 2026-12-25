// crownfall.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What crownfall.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [golds, silvers, winner, cursor] = ['golds', 'silvers', 'winner', 'theCursor'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
// a click in a cell: its column and row, counted from 1
const [left, top, wide, high] = ['x', 'y', 'tileWidth', 'tileHeight'].map(side => page.at(`theBoard.${side}`));
const click = (column, row) => {
  page.point(left + wide * (column - 0.5), top + high * (row - 0.5));
  page.click(0);
  page.frame(1 / 60);
};

const letters = { crown: 'k', sage: 'q', tower: 't', lance: 'l', footman: 'f' };
const board = () => page.at('Array.from({ length: 36 }, (_, cell) => boardNow()[cell] ?? "")').map(kind => {
  const [side, look] = kind.split(' ');
  return !kind ? '.' : side === 'gold' ? letters[look].toUpperCase() : letters[look];
}).join('').match(/.{6}/g);
const marked = kind => page.at(`${kind}.map(cellOf).sort((one, two) => one - two).join()`);
// a board of its own making: capitals gold
const lay = (turn, ...rows) => {
  page.at(`{
    const makers = { k: makeSilvercrown, q: makeSilversage, t: makeSilvertower, l: makeSilverlance, f: makeSilverfootmen,
      K: makeGoldcrown, Q: makeGoldsage, T: makeGoldtower, L: makeGoldlance, F: makeGoldfootmen };
    theBoard.things.forEach(pieces => pieces.length = 0);
    [...'${rows.join('')}'].forEach((letter, cell) => { if (letter !== '.') putOnBoard(makers[letter](), theBoard, cell); });
    letGo(theCursor);
    theCursor.look = 'free';
    giveTurn(${turn});
  }`);
};
page.draw();

press('Digit2');
assert.deepStrictEqual(board(), ['tlqklt', 'ffffff', '......', '......', 'FFFFFF', 'TLQKLT']);
click(1, 6); // shut in
assert.strictEqual(cursor.look, 'free');
click(2, 5);
assert.deepStrictEqual([cursor.look, marked('movemark')], ['held', '18,19,20']);
page.draw();
click(2, 4);
assert.deepStrictEqual([board()[3], silvers.turn, marked('lastmark')], ['.F....', 1, '19,25']);

// a slide goes on until something stops it, and takes that when it is the other side's
lay('golds', 'k.....', 'f.....', '......', 'T..F..', '......', '.....K');
click(1, 4);
assert.strictEqual(marked('movemark'), '6,12,19,20,24,30');
click(1, 1);
assert.strictEqual(golds.turn, 1);
click(1, 2);
assert.deepStrictEqual([board()[1], board()[3], silvers.turn], ['T.....', '...F..', 1]);
page.draw();

// a footman takes on the slant only, and is a sage on the far row
lay('golds', 'k.f...', '...F..', '......', '......', '......', '.....K');
click(4, 2);
assert.strictEqual(marked('movemark'), '2,3,4');
click(3, 1);
assert.strictEqual(board()[0], 'k.Q...');

// the crown taken, it is over; so it is with two lone crowns, or no way to go
lay('golds', 'k.....', '......', '......', 'T.....', '......', '.....K');
click(1, 4);
click(1, 1);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'gold']);
page.draw();
press('Space', 'Digit2');
assert.strictEqual(board()[0], 'tlqklt');
lay('golds', 'k.....', '......', '......', '......', '....f.', '.....K');
click(6, 6);
click(5, 5);
page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'draw']);

// against the computer: it takes the most it can
press('Space', 'Digit1');
lay('golds', '.....k', '......', 't..F..', '......', 'Q.F...', '.....K');
click(3, 5);
click(3, 4);
press('KeyW');
for (let i = 0; i < 900 && !golds.turn; ++i) page.frame(1 / 60);
assert.deepStrictEqual([golds.turn, board()[4], board()[2]], [1, 't.....', '...F..']);

// it plays both sides to the end
while (state() !== 'title') { page.at('push(states.over)'); page.frame(1 / 60); press('Space'); }
press('Digit0');
lay('golds', 'k.....', 'f....f', '......', '......', 'F....F', 'T....K');
for (let i = 0; i < 100000 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();
assert.match(page.html, /<title>Crownfall<\/title>/);

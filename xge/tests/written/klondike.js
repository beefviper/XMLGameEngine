// klondike.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What klondike.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [stock, waste, foundations, columns, hand, cards] = ['stock', 'waste', 'foundations', 'columns', 'hand', 'cards'].map(page.at);
const piles = [...page.at('piles')];
const press = key => { page.tap(key); page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const card = (rank, suit) => cards.find(one => one.rank === rank && one.suit === suit);
// Every card on a pile taken away, and these laid on it, the last on top.
const lay = (pile, ...laid) => {
  for (const { has } of piles) for (const one of laid) if (has.includes(one)) has.splice(has.indexOf(one), 1);
  for (const one of laid) one.look = 'face';
  pile.has.splice(0, pile.has.length, ...laid);
  page.at('layOut')(pile);
};
const over = (thing, dy = 5) => { page.point(thing.x + 48, thing.y + dy); page.frame(1 / 60); };
const button = (which, down) => { page.at('keyChanged')(['MouseLeft', 'MouseMiddle', 'MouseRight'][which], down); page.frame(1 / 60); };

page.draw();
press('KeyD');
press('Digit1');
page.draw();
assert.deepStrictEqual([stock.has.length, ...columns.map(({ has }) => has.length)], [24, 1, 2, 3, 4, 5, 6, 7]);
assert.ok(columns.every(({ has }) => has.every((one, i) => one.look === (i === has.length - 1 ? 'face' : 'back'))));
assert.strictEqual(columns[6].has[6].y, columns[6].y + 6 * 9);

// three at a time, those three spread; taken back, and turned again
press('Space');
press('Space');
assert.deepStrictEqual([stock.has.length, waste.has.map(({ x }) => x - waste.x).join()], [18, '0,0,0,0,24,48']);
press('KeyU');
assert.deepStrictEqual([stock.has.length, waste.has.length, stock.has.at(-1).look], [21, 3, 'back']);

// a red queen onto a black king with what lies on it, by dragging: the card under
// it is turned up; then the move back
lay(columns[0], card(13, 1));
lay(columns[1], card(5, 1), card(12, 2), card(11, 3));
columns[1].has[0].look = 'back';
page.at('layOut')(columns[1]);
over(card(12, 2));
button(0, true);
assert.deepStrictEqual([...hand.held], [card(12, 2), card(11, 3)]);
over(columns[0], 60);
page.draw();
button(0, false);
assert.deepStrictEqual([...columns[0].has], [card(13, 1), card(12, 2), card(11, 3)]);
assert.deepStrictEqual([hand.look, card(5, 1).look, card(11, 3).y], ['free', 'face', columns[0].y + 64]);
press('KeyU');
assert.deepStrictEqual([columns[0].has.length, columns[1].has.length, card(5, 1).look], [1, 3, 'back']);

// let go where it is not taken, it goes back; an empty column takes a king only
over(card(11, 3));
button(0, true);
over(columns[0], 60);
button(0, false);
assert.ok(columns[1].has.at(-1) === card(11, 3) && hand.look === 'free');
lay(columns[2]);
over(card(11, 3));
press('Space');
over(columns[2]);
press('Space');
assert.strictEqual(hand.look, 'held');
press('KeyU');
assert.ok(columns[1].has.at(-1) === card(11, 3) && hand.look === 'free' && hand.held.length === 0);

// home by itself with the right button: an ace, then its two, not a three
lay(columns[3], card(3, 4), card(2, 4), card(1, 4));
for (const left of [2, 1]) {
  over(columns[3].has.at(-1));
  button(2, true);
  button(2, false);
  assert.strictEqual(columns[3].has.length, left);
}
assert.deepStrictEqual([...foundations[0].has], [card(1, 4), card(2, 4)]);

// all turned up, the rest goes home by itself
for (const { has } of piles) has.length = 0;
for (let suit = 1; suit <= 4; ++suit) {
  lay(foundations[suit - 1], ...Array.from({ length: 11 }, (_, i) => card(i + 1, suit)));
  lay(columns[suit], card(13, suit), card(12, suit));
}
for (let i = 0; i < 100 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();
press('Space');
assert.strictEqual(state(), 'title');

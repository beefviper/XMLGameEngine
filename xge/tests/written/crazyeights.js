// crazyeights.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What crazyeights.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [cards, stock, discard, mine, theirs] = ['cards', 'stock', 'discard', 'mine', 'theTheirs'].map(page.at);
const [you, computer, count, winner] = ['you', 'computer', 'count', 'winner'].map(page.at);
const lay = page.at('lay');
const frames = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const press = key => { page.tap(key); page.frame(1 / 60); };
const card = (rank, suit) => cards.find(each => each.rank === rank && each.suit === suit);
const names = pile => pile.has.map(({ rank, suit }) => `${rank}.${suit}`).join(' ');
// A game with these cards: the rest are the stock.
const set = (yours, others, top) => {
  if (page.at('current() === states.paused')) press('Pause');
  page.at('newGame')();
  press('Digit1');
  page.at('gather')(cards, stock);
  for (const [pile, list] of [[mine, yours], [theirs, others], [discard, [top]]]) {
    const chosen = list.map(([rank, suit]) => card(rank, suit));
    stock.has.splice(0, 52, ...stock.has.filter(each => !chosen.includes(each)));
    lay(chosen, pile);
  }
  page.frame(1 / 60);
};
const pointAt = each => { you.on = mine; you.at = mine.has.indexOf(each); page.frame(1 / 60); };

// The deal: seven each, one turned up, yours by suit, then by rank.
press('Digit1');
assert.deepStrictEqual([mine, theirs, discard, stock].map(({ has }) => has.length), [7, 7, 1, 37]);
assert.ok(mine.has.every(({ look }) => look === 'face') && theirs.has.every(({ look }) => look === 'back'));
assert.ok(mine.has.every(({ rank, suit }, i) => !i || suit * 13 + rank > mine.has[i - 1].suit * 13 + mine.has[i - 1].rank));
assert.deepStrictEqual([you.turn, you.look, computer.turn, computer.look], [1, 'free', 0, 'waiting']);

// A card goes on by its rank or its suit, the turn goes on, and yours are off then.
set([[13, 3], [5, 1], [9, 2]], [[3, 3], [4, 3]], [5, 2]);
assert.strictEqual(names(mine), '5.1 9.2 13.3');
pointAt(card(5, 1));
assert.strictEqual(card(5, 1).y, mine.y - 16, 'lifted');
press('Space');
assert.strictEqual(names(discard), '5.2 5.1');
assert.deepStrictEqual([you.turn, you.look, computer.look], [0, 'waiting', 'free']);
press('ArrowUp');
press('Space');
assert.strictEqual(you.on, mine);
assert.strictEqual(names(mine), '9.2 13.3');

// The computer has none that goes: after a moment it goes to the stock, and draws a
// beat later, until one does.
assert.ok(Math.abs(computer.y - (theirs.y - 4)) < 1);
frames(0.6);
assert.strictEqual(computer.on, stock);
assert.strictEqual(theirs.has.length, 2);
stock.has.push(...stock.has.splice(stock.has.indexOf(card(7, 1)), 1));
frames(0.5);
assert.strictEqual(names(theirs), '7.1 3.3 4.3');
assert.strictEqual(card(7, 1).look, 'back');
frames(1.1);
assert.strictEqual(names(discard), '5.2 5.1 7.1');
assert.strictEqual(card(7, 1).look, 'face');
assert.strictEqual(you.turn, 1);

// One that does not go stays yours, and the turn with it.
set([[13, 3], [9, 2]], [[3, 3]], [5, 1]);
pointAt(card(9, 2));
press('Space');
assert.strictEqual(names(mine), '9.2 13.3');
assert.deepStrictEqual([you.turn, count.passes], [1, 0]);

// The keys go along your cards, and to the stock, which gives one.
press('ArrowRight');
assert.strictEqual(you.at, 1);
press('ArrowUp');
assert.strictEqual(you.on, stock);
press('Space');
assert.strictEqual(mine.has.length, 3);
assert.strictEqual(you.on, stock);
assert.strictEqual(you.turn, 1);

// The mouse: a click on a card plays it.
set([[5, 3], [9, 1]], [[3, 3]], [5, 1]);
page.point(mine.x + 20, mine.y + 30);
page.frame(1 / 60);
page.click(0);
page.frame(1 / 60);
assert.strictEqual(names(discard), '5.1 9.1');

// An eight goes on anything; the turn stays until its suit is named, and that is
// followed.
set([[8, 3], [2, 4], [6, 1]], [[3, 1], [4, 4]], [5, 1]);
pointAt(card(8, 3));
press('Space');
assert.strictEqual(names(discard), '5.1 8.3');
assert.deepStrictEqual([you.turn, you.look], [1, 'calling']);
pointAt(card(2, 4));
press('Space');
assert.strictEqual(discard.called, 4);
assert.strictEqual(page.at('called').words(), 'diamonds');
assert.strictEqual(you.turn, 0);
frames(1.1);
assert.strictEqual(names(discard), '5.1 8.3 4.4');
assert.strictEqual(discard.called, 0);

// Of several the computer lays one of the suit it holds most of, an eight last, and
// names the suit it holds most of.
set([[5, 3], [2, 4], [3, 4]], [[9, 1], [3, 2], [5, 2], [8, 4]], [5, 1]);
pointAt(card(5, 3));
press('Space');
frames(1.1);
assert.strictEqual(names(discard), '5.1 5.3 5.2');
set([[5, 3], [2, 4], [3, 4]], [[9, 1], [3, 2], [7, 2], [8, 4]], [5, 1]);
pointAt(card(5, 3));
press('Space');
frames(1.1);
assert.strictEqual(names(discard), '5.1 5.3 8.4');
assert.deepStrictEqual([computer.turn, computer.look], [1, 'calling']);
frames(1.1);
assert.strictEqual(discard.called, 2);
assert.strictEqual(you.turn, 1);

// An empty stock takes back what was discarded but the top, and one that is empty
// with nothing to take back lets a player pass.
set([[13, 3]], [[3, 3]], [5, 1]);
lay(stock.has.splice(0), discard);
you.on = stock;
page.frame(1 / 60);
const top = discard.has.at(-1);
press('Space');
assert.deepStrictEqual([...discard.has], [top]);
assert.strictEqual(stock.has.length, 49);
lay(stock.has.splice(0), theirs);
const last = mine.has[0];
discard.has[0] = theirs.has.splice(theirs.has.findIndex(({ rank, suit }) => rank !== last.rank && rank !== 8 && suit !== last.suit), 1, discard.has[0])[0];
discard.has[0].look = 'face';
pointAt(last);
press('Space');
assert.deepStrictEqual([mine.has.length, count.passes, you.turn], [1, 1, 0]);

// The first out wins.
set([[5, 3]], [[3, 3]], [5, 1]);
pointAt(card(5, 3));
press('Space');
assert.ok(page.at('current() === states.over'));
assert.strictEqual(winner.look, 'you');
press('Space');

// 0 has the computer play yours too, and 1 has you play them again.
press('Digit0');
for (let i = 0; i < 600 && page.at('current() === states.playing'); ++i) frames(1);
assert.ok(page.at('current() === states.over'));
assert.strictEqual([mine, theirs, discard, stock].reduce((sum, { has }) => sum + has.length, 0), 52);
press('Space');
press('Digit1');
frames(5);
assert.strictEqual(you.turn, 1);

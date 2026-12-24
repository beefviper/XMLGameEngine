// spades.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What spades.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [cards, stock, trick, table] = ['cards', 'stock', 'trick', 'table'].map(page.at);
const players = [...page.at('players')];
const [you, west, north, east] = players;
const lay = page.at('lay');
const frames = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const press = key => { page.tap(key); page.frame(1 / 60); };
const card = name => cards.find(({ rank, suit }) => `${rank}.${suit}` === name);
const names = ({ has }) => has.map(({ rank, suit }) => `${rank}.${suit}`).join(' ');
const held = () => players.map(({ own }) => own.has.length);
const pointAt = name => { Object.assign(you, { on: you.own, at: you.own.has.indexOf(card(name)) }); page.frame(1 / 60); };
const play = name => { pointAt(name); press('Space'); };
// These hands, the rest in the stock, after so many tricks: the turn is yours.
const set = (hands, { laid = '2.3', tricks = 0, bids = [3, 3, 3, 3] } = {}) => {
  page.at('gather')(cards, stock);
  hands.forEach((hand, i) => {
    const dealt = hand.split(' ').map(card);
    stock.has.splice(0, 52, ...stock.has.filter(each => !dealt.includes(each)));
    lay(dealt, players[i].own);
  });
  trick.laid = laid.split(' ').filter(Boolean).map(card);
  players.forEach((player, i) => Object.assign(player, { bid: bids[i], won: 0 }));
  for (const { plays } of [west, north, east]) plays.look = 'taker';
  Object.assign(table, { look: 'playing', tricks });
  page.at('giveTurn')(you);
  page.frame(1 / 60);
};
const untilFull = () => { for (let i = 0; i < 300 && table.look !== 'full'; ++i) page.frame(1 / 60); };

// The deal: thirteen each, and each bids the tricks its cards look good for.
press('Digit1');
frames(0.5);
assert.deepStrictEqual([table.look, ...held()], ['bid', 13, 13, 13, 13]);
assert.ok(you.own.has.every(({ look }) => look === 'face') && north.own.has.every(({ look }) => look === 'back'));
assert.strictEqual(card('1.4').worth, 14);
const reckon = page.at('reckon');
assert.deepStrictEqual([west, north, east].map(({ bid }) => bid), [west, north, east].map(({ own }) => reckon(own)));
assert.strictEqual(you.bid, Math.max(reckon(you.own), 1));

// Your bid, from none to thirteen.
for (let i = 0; i < 15; ++i) press('KeyS');
page.frame(1 / 60);
assert.strictEqual(you.bid, 0);
for (let i = 0; i < 15; ++i) press('ArrowUp');
page.frame(1 / 60);
assert.strictEqual(you.bid, 13);
press('Space');
assert.deepStrictEqual([table.look, table.usbid, table.thembid, you.turn], ['playing', 13 + north.bid, west.bid + east.bid, 1]);
press('ArrowUp');
assert.strictEqual(you.bid, 13);

// The suit led is followed, and spades lead only once one has been laid.
set(['5.1 9.3 5.4', '3.3 6.1', '4.3 7.1', '5.3 8.1']);
play('5.1');
assert.strictEqual(names(trick), '', 'spades are not yet broken');
play('9.3');
untilFull();
assert.strictEqual(names(trick), '9.3 3.3 4.3 5.3');
assert.strictEqual(page.at('taker').words(), 'the trick: yours');
frames(1.4);
assert.deepStrictEqual([table.tricks, you.won, stock.has.length, you.turn], [1, 1, 47, 1]);
trick.laid.push(card('9.1'));
play('5.1');
assert.strictEqual(names(trick), '5.1');
set(['5.1 6.1', '9.1', '7.1', '8.1']);
play('5.1');
assert.strictEqual(names(trick), '5.1', 'or with nothing else');

// A spade takes any other suit. A partner's trick is left to it.
set(['10.4 2.4', '3.1 9.2', '6.1 8.2', '11.4 13.4']);
play('10.4');
untilFull();
assert.strictEqual(names(trick), '10.4 3.1 6.1 11.4');
frames(1.5);
assert.deepStrictEqual([north.won, west.won], [1, 0]);
set(['1.4 2.4', '3.4 9.2', '6.1 8.2', '11.4 13.4']);
play('1.4');
untilFull();
assert.strictEqual(names(trick), '1.4 3.4 8.2 11.4');

// One that bid none keeps out of the trick.
set(['10.4 2.4', '9.4 13.4 3.4', '4.4', '5.4'], { bids: [3, 0, 3, 3] });
west.plays.look = 'ducker';
play('10.4');
frames(1.1);
assert.strictEqual(names(trick).slice(0, 8), '10.4 9.4');

// The mouse plays a card too.
set(['10.4 2.4', '3.4', '4.4', '5.4']);
page.point(you.own.x + 10, you.own.y + 30);
page.frame(1 / 60);
page.click(0);
page.frame(1 / 60);
assert.strictEqual(names(trick), '2.4');

// The hand over, by what each bid and took.
const score = (bids, won, before = {}) => {
  Object.assign(table, { us: 0, them: 0, usbags: 0, thembags: 0, usbid: bids[0] + bids[2], thembid: bids[1] + bids[3], look: 'playing', tricks: 13 }, before);
  players.forEach((player, i) => Object.assign(player, { bid: bids[i], won: won[i] }));
  page.frame(1 / 60);
  return [table.us, table.usbags, table.them, table.thembags];
};
assert.deepStrictEqual(score([3, 4, 2, 3], [4, 4, 2, 3]), [51, 1, 70, 0]);
assert.strictEqual(table.look, 'done');
assert.deepStrictEqual(score([5, 4, 2, 3], [4, 4, 2, 3]), [-70, 0, 70, 0]);
assert.deepStrictEqual(score([0, 4, 4, 0], [0, 4, 7, 2]), [143, 3, -58, 2], 'none bid: a hundred, kept or lost');
score([3, 4, 2, 3], [4, 4, 2, 3], { usbags: 9 });
page.frame(1 / 60);
assert.deepStrictEqual([table.us, table.usbags], [-49, 0], 'ten bags cost a hundred');

// The next hand; the one after you leads.
press('Space');
frames(0.5);
assert.deepStrictEqual([table.look, table.first, ...held()], ['bid', 2, 13, 13, 13, 13]);
press('Space');
assert.strictEqual(west.turn, 1);

// At 500 the higher wins; the same goes on.
score([3, 4, 2, 3], [3, 4, 3, 3], { us: 500, them: 481 });
page.frame(1 / 60);
assert.deepStrictEqual([table.us, table.them, page.at('current() === states.playing')], [551, 551, true]);
score([3, 4, 2, 3], [3, 3, 3, 4], { us: 400, them: 431 });
page.frame(1 / 60);
assert.ok(page.at('current() === states.over'));
assert.strictEqual(page.at('winner').look, 'them');
press('Space');

// With nobody playing the computer bids and plays for you.
press('Digit0');
frames(80);
assert.ok(table.first >= 2 && table.us !== 0 && table.them !== 0);

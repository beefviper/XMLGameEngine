// hearts.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What hearts.xml written out as a page must do.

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
const set = (hands, { laid = '2.3', tricks = 0 } = {}) => {
  page.at('gather')(cards, stock);
  hands.forEach((hand, i) => {
    const dealt = hand.split(' ').map(card);
    stock.has.splice(0, 52, ...stock.has.filter(each => !dealt.includes(each)));
    lay(dealt, players[i].own);
  });
  trick.laid = laid.split(' ').filter(Boolean).map(card);
  for (const { own } of players) own.look = 'playing';
  Object.assign(table, { look: 'playing', tricks });
  page.at('giveTurn')(you);
  page.frame(1 / 60);
};
const untilFull = () => { for (let i = 0; i < 300 && table.look !== 'full'; ++i) page.frame(1 / 60); };

// The deal: thirteen each, yours by suit and rank, the ace high.
press('Digit1');
assert.deepStrictEqual(held(), [13, 13, 13, 13]);
assert.ok(you.own.has.every(({ look }) => look === 'face') && north.own.has.every(({ look }) => look === 'back'));
assert.ok(you.own.has.every(({ worth, suit }, i, { [i - 1]: before }) => !before || suit * 14 + worth > before.suit * 14 + before.worth));
assert.strictEqual(card('1.4').worth, 14);
assert.deepStrictEqual([card('12.1'), card('3.2'), card('3.1')].map(({ points }) => points), [13, 1, 0]);

// Three to give away: chosen, let go again, never a fourth, and lifted.
const at = i => { you.at = i; page.frame(1 / 60); };
at(0);
press('Space');
assert.ok(you.own.has[0].selected);
at(5);
assert.strictEqual(you.own.has[0].y, you.own.y - 24);
at(0);
press('Space');
assert.ok(!you.own.has[0].selected);
page.point(20, 500); // over nothing
page.click(0);
page.frame(1 / 60);
assert.strictEqual(page.at('selected')(you.own).length, 0);
const given = [you.own.has[2], you.own.has[4], you.own.has[6]];
for (const i of [2, 4, 6]) { you.byMouse = false; at(i); press('Space'); }
assert.deepStrictEqual(given.map(each => each.selected), [true, true, true]);
assert.deepStrictEqual(players.map(({ turn }) => turn), [0, 1, 0, 0]);

// Yours do nothing on another's turn. West gives its points away first, then its highest.
press('Space');
const harm = ({ points, worth }) => points * 100 + worth;
const best = [...west.own.has].sort((one, other) => harm(other) - harm(one)).slice(0, 3);
frames(3.7);
assert.ok(best.every(({ selected }) => selected));
assert.strictEqual(page.at('selected')(west.own).length, 3);

// All given, they go on to the left, and who has the two of clubs leads it.
frames(8);
assert.ok(given.every(each => west.own.has.includes(each) || trick.laid.includes(each)));
assert.ok(trick.laid[0] === card('2.3') || you.turn && you.own.has.includes(card('2.3')));
assert.ok(cards.every(({ selected }) => !selected));

// The suit led is followed: a card that may not go stays yours, and the turn too.
set(['2.3 9.3 5.1 1.2', '3.3 4.4', '4.3 5.4', '5.3 6.4'], { laid: '' });
play('9.3');
assert.strictEqual(names(trick), '', 'the two of clubs opens');
play('2.3');
assert.strictEqual(names(trick), '2.3');
assert.strictEqual(trick.has[0].by, you);
untilFull();
assert.strictEqual(names(trick), '2.3 3.3 4.3 5.3');
assert.strictEqual(page.at('taker').words(), 'the trick: east\'s');
assert.deepStrictEqual([table.look, players.some(({ turn }) => turn)], ['full', false]);
frames(1.4);
assert.deepStrictEqual([table.tricks, trick.has.length, stock.has.length, east.turn], [1, 0, 46, 1]);

// No points on the first trick while another may go.
set(['3.3 6.1', '12.1 4.4 5.2', '4.3', '5.3'], { laid: '' });
play('3.3');
frames(1.1);
assert.strictEqual(names(trick), '3.3 4.4');

// Hearts lead only once one has been laid, or with nothing else.
set(['5.2 5.1', '6.1', '7.1', '8.1']);
play('5.2');
assert.strictEqual(names(you.own), '5.1 5.2');
assert.strictEqual(you.turn, 1);
trick.laid.push(card('9.2'));
play('5.2');
assert.strictEqual(names(trick), '5.2');
set(['5.2 6.2', '6.1', '7.1', '8.1']);
play('5.2');
assert.strictEqual(names(trick), '5.2');

// The computer: with none of the suit the worst goes; else the highest that loses,
// the last to lay taking it with its highest.
set(['10.4 2.4', '12.1 9.2 1.3', '9.4 3.4 12.4', '11.4 13.4']);
play('10.4');
untilFull();
assert.strictEqual(names(trick), '10.4 12.1 9.4 13.4');
frames(1.5);
assert.strictEqual(east.got, 13);

// The mouse plays a card too.
set(['10.4 2.4', '3.4', '4.4', '5.4']);
page.point(you.own.x + 10, you.own.y + 30);
page.frame(1 / 60);
page.click(0);
page.frame(1 / 60);
assert.strictEqual(names(trick), '2.4');

// The hand over: each one's points to its score, or all 26 to the others.
players.forEach((player, i) => { player.score = [10, 20, 30, 40][i]; });
set(['10.4', '3.4', '4.4', '5.4'], { tricks: 12 });
players.forEach((player, i) => { player.got = [1, 5, 7, 13][i]; });
table.tricks = 13;
page.frame(1 / 60);
assert.deepStrictEqual(players.map(({ score }) => score), [11, 25, 37, 53]);
assert.strictEqual(table.look, 'done');
press('Space');
frames(0.5);
assert.deepStrictEqual([table.look, table.way, ...held()], ['passing', 2, 13, 13, 13, 13]);
players.forEach((player, i) => { player.got = [0, 26, 0, 0][i]; });
Object.assign(table, { look: 'playing', tricks: 13 });
page.frame(1 / 60);
assert.deepStrictEqual(players.map(({ score }) => score), [37, 25, 63, 79]);
assert.strictEqual(page.at('message').look, 'moon');

// Someone at 100: the lowest wins.
east.score = 100;
page.frame(1 / 60);
assert.ok(page.at('current() === states.over'));
assert.strictEqual(page.at('winner').look, 'west');
press('Space');
assert.deepStrictEqual(players.map(({ score, got }) => score + got), [0, 0, 0, 0]);

// With nobody playing the computer deals the next hand too, once the score has been
// there to read.
press('Digit0');
const until = (seconds, done) => { for (let i = 0; i < seconds * 60 && !done(); ++i) page.frame(1 / 60); };
until(120, () => table.look === 'done');
assert.strictEqual(table.look, 'done');
frames(1.5);
assert.strictEqual(table.look, 'done');
until(2, () => table.look === 'passing');
assert.deepStrictEqual([table.look, table.way], ['passing', 2]);

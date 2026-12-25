// holdem.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What holdem.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [cards, stock, board, yours, theirs, table, hand, street, result] = ['cards', 'stock', 'board', 'yours', 'theirs', 'table', 'hand', 'street', 'theResult'].map(page.at);
const [you, cpu] = [...page.at('players')];
const [lay, bestOf, strengthOf, oddsOf] = ['lay', 'bestOf', 'strengthOf', 'oddsOf'].map(page.at);
const frames = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const press = key => { page.tap(key); page.frame(1 / 60); };
const card = name => cards.find(({ rank, suit }) => `${rank}.${suit}` === name);
const some = names => names.split(' ').map(card);
// These cards for each, and these on the board as they come.
const set = (your, their, coming) => {
  page.at('gather')(cards, stock);
  const dealt = some(`${your} ${their} ${coming}`);
  stock.has.splice(0, 52, ...stock.has.filter(each => !dealt.includes(each)), ...some(coming).reverse());
  lay(some(your), yours);
  lay(some(their), theirs, 'back');
  assert.strictEqual(new Set([yours, theirs, stock].flatMap(({ has }) => has)).size, 52);
};
const chips = () => [you.chips, cpu.chips, table.pot];

// Each kind of hand, by the best five of seven.
const kinds = [
  '1.2 13.3 2.1 7.4 9.3 11.2 4.1', '1.2 1.3 2.1 7.4 9.3 11.2 4.1', '1.2 1.3 2.1 7.4 9.3 2.2 4.1', '1.2 1.3 1.1 7.4 9.3 11.2 4.1',
  '1.2 2.3 3.1 4.4 5.3 11.2 11.1', '1.2 2.2 9.2 4.2 5.3 11.2 11.1', '1.2 1.3 11.4 4.4 5.3 11.2 11.1', '11.3 1.3 11.4 4.4 5.3 11.2 11.1',
  '10.2 13.2 12.2 11.2 1.2 2.3 3.1',
].map(some);
assert.deepStrictEqual(kinds.map(seven => bestOf(seven).pattern), [0, 1, 2, 3, 4, 5, 6, 7, 8]);
const isBetter = (one, other) => strengthOf(some(one)) > strengthOf(some(other));
assert.ok(kinds.every((seven, i) => i === 0 || strengthOf(seven) > strengthOf(kinds[i - 1])));
assert.ok(isBetter('2.1 3.2 4.3 5.4 6.1 13.1 13.2', '1.1 2.2 3.3 4.4 5.1 13.3 13.4')); // from the ace is the lowest
assert.ok(isBetter('9.1 9.2 1.3 5.4 3.1 2.1 7.2', '9.3 9.4 13.3 12.4 3.1 2.1 7.2')); // the ace beside the pair
assert.strictEqual(bestOf(some('12.1 13.1 1.1 2.1 3.2 7.2 8.3')).pattern, 0); // no row goes round
assert.strictEqual(bestOf(some('2.1 3.1 4.1 5.1 9.1 6.2 13.3')).pattern, 5); // a row and a suit that are not the same five
// three pairs: the best two, then the highest of the rest
assert.deepStrictEqual([...bestOf(some('4.1 4.2 9.1 9.2 6.1 6.2 12.1')).worths], [9, 9, 6, 6, 12]);
assert.deepStrictEqual([...bestOf(some('4.1 4.2 4.3 9.1 9.2 9.3 12.1')).worths], [9, 9, 9, 4, 4]);

// The first deal: blinds of 5 and 10, two cards each, yours seen; you, the button, first.
press('Digit1');
assert.deepStrictEqual([page.at('current() === states.playing'), hand.look, stock.has.length], [true, 'done', 52]);
press('Space');
frames(0.5);
assert.deepStrictEqual([...chips(), table.owed], [495, 490, 15, 5]);
assert.deepStrictEqual([yours, theirs, board, stock].map(({ has }) => has.length), [2, 2, 0, 48]);
assert.ok(yours.has.every(({ look }) => look === 'face') && theirs.has.every(({ look }) => look === 'back'));
assert.deepStrictEqual([you.turn, you.look, street.look], [1, 'act', 'preflop']);

// A call; the computer takes a moment, and what you press meanwhile does nothing. With
// aces it bets.
set('2.1 7.2', '1.1 1.2', '1.3 1.4 9.1 5.3 12.4');
assert.ok(oddsOf(theirs) > 75 && oddsOf(yours) < 50);
press('Space');
assert.deepStrictEqual([...chips(), cpu.turn], [490, 490, 20, 1]);
press('Space');
press('KeyW');
press('KeyX');
frames(0.6);
assert.deepStrictEqual([...chips(), cpu.turn, hand.look], [490, 490, 20, 1, 'betting']);
frames(0.4);
assert.deepStrictEqual([...chips(), table.owed, table.raises, you.turn], [490, 480, 30, 10, 1, 1]);

// A call: the flop, where the other one is first, and bets its four aces.
press('Space');
frames(0.1);
assert.deepStrictEqual([board.has.map(({ rank }) => rank).join(), street.look, cpu.turn], ['1,1,9', 'flop', 1]);
assert.strictEqual(oddsOf(theirs), 100);
frames(0.9);
assert.deepStrictEqual([...chips(), table.raises], [480, 470, 50, 1]);
// a raise, and it raises back; after three you can only call
press('KeyW');
frames(1);
assert.deepStrictEqual([table.raises, table.owed, you.look], [3, 10, 'callonly']);
press('KeyW');
assert.strictEqual(you.turn, 1);
press('Space');
frames(0.1);
assert.deepStrictEqual([...chips(), table.bet, street.look, board.has.length], [450, 450, 100, 20, 'turn', 4]);
// a fold gives it the pot, its cards unseen
frames(1);
press('KeyX');
assert.deepStrictEqual([...chips(), hand.look, result.look], [450, 550, 0, 'done', 'youfold']);
assert.ok(theirs.has.every(({ look }) => look === 'back'));

// The next hand the computer has the button; with little it does not pay a bet.
press('Space');
frames(0.5);
assert.deepStrictEqual([you.chips, cpu.chips, cpu.turn, table.owed], [440, 545, 1, 5]);
set('1.1 1.2', '2.1 3.2', '1.3 1.4 9.1 5.3 12.4');
table.owed = 15;
frames(0.9);
assert.deepStrictEqual([hand.look, result.look, table.pot], ['done', 'cpufolds', 0]);
assert.strictEqual(you.chips + cpu.chips, 1000);

// A showdown: both hands seen, the pot to the better, and halved between equals.
const showdown = (your, their, coming) => {
  press('Space');
  frames(0.5);
  set(your, their, '3.1 4.2 8.3 9.4 13.1');
  lay(some(coming), board);
  Object.assign(table, { owed: 0, acted: 2, pot: 40 });
  Object.assign(you, { chips: 480 });
  Object.assign(cpu, { chips: 480 });
  street.look = 'river';
  frames(0.1);
  assert.deepStrictEqual([hand.look, theirs.has[0].look, table.pot, you.turn], ['done', 'face', 0, 1]);
  return [you.chips, cpu.chips, result.look];
};
const rest = '2.3 6.4 7.1 10.2 12.3';
assert.deepStrictEqual(showdown('1.1 1.2', '13.2 13.3', rest), [520, 480, 'youwin']);
assert.strictEqual(page.at('yourchips').words(), 'you: 520 chips, a pair');
assert.deepStrictEqual(showdown('13.2 13.3', '1.1 1.2', rest), [480, 520, 'cpuwins']);
assert.deepStrictEqual(showdown('1.1 5.2', '1.2 5.3', rest), [500, 500, 'split']);

// Short of what is owed: all it has, what cannot be matched goes back, and the cards
// come without a bet.
press('Space');
frames(0.5);
set('1.1 1.2', '13.2 13.3', '2.3 6.4 7.1 10.2 12.3');
Object.assign(table, { owed: 20, pot: 60, raises: 1 });
Object.assign(you, { chips: 15 });
Object.assign(cpu, { chips: 925 });
page.at('giveTurn')(you);
page.frame(1 / 60);
assert.strictEqual(you.look, 'allin');
press('Space');
frames(0.2);
assert.deepStrictEqual([hand.look, board.has.length, ...chips()], ['done', 5, 70, 930, 0]);

// Short of the big blind the match is lost; then a new one.
Object.assign(you, { chips: 5 });
Object.assign(cpu, { chips: 995 });
page.frame(1 / 60);
assert.deepStrictEqual([page.at('current() === states.over'), page.at('winner').look], [true, 'computer']);
press('Space');
assert.deepStrictEqual(chips(), [500, 500, 0]);

// Watched, it plays both, hand after hand, and no chip is lost.
assert.ok(page.at('current() === states.title'));
press('Digit0');
let hands = 0;
let before = hand.look;
for (let i = 0; i < 60 * 60; ++i) {
  page.frame(1 / 60);
  assert.strictEqual(you.chips + cpu.chips + table.pot, 1000);
  if (hand.look !== before && hand.look === 'done') ++hands;
  before = hand.look;
}
assert.ok(hands > 2);

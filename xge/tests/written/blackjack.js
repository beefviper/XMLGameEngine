// blackjack.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What blackjack.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [cards, stock, dealer, player, split] = ['cards', 'stock', 'dealer', 'player', 'theSplit'].map(page.at);
const [table, result, result2] = ['table', 'theResult', 'result2'].map(page.at);
const worthOf = page.at('worthOf');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const press = key => { page.tap(key); page.frame(1 / 60); };
// The next cards of the stock: these ranks, the first the first dealt.
const stack = (...ranks) => {
  const chosen = ranks.map(rank => stock.has.splice(stock.has.findIndex(card => card.rank === rank), 1)[0]);
  stock.has.push(...chosen.reverse());
};
const deal = (...ranks) => {
  if (table.look === 'done') press('Space');
  stack(...ranks);
  press('Space');
  frames(2);
};
const settled = () => {
  for (let i = 0; i < 600 && table.look !== 'done'; ++i) page.frame(1 / 60);
  return result.look;
};

page.draw();
page.tap('Digit1');
frames(2);
assert.deepStrictEqual([cards.length, stock.has.length], [52, 52]);
assert.ok(stock.has.every(card => card.look === 'back' && card.x === stock.x));
page.draw();

// the bet, no less than ten and no more than a hundred
press('KeyA');
frames(1);
assert.strictEqual(table.bet, 10);
press('KeyD');
assert.strictEqual(table.bet, 20);

// two cards each, the dealer's second face down; a hit, and the dealer draws to 17
deal(5, 6, 9, 10, 4, 1);
assert.deepStrictEqual([table.look, table.bank, worthOf(player), worthOf(dealer)], ['playing', 180, 14, 6]);
assert.deepStrictEqual([...dealer.has].map(card => card.look), ['face', 'back']);
assert.deepStrictEqual([...player.has].map(card => card.x - player.x), [0, 48]);
press('KeyW');
assert.strictEqual(worthOf(player), 18);
press('KeyS');
assert.strictEqual(settled(), 'win');
assert.deepStrictEqual([worthOf(dealer), dealer.has.length, table.bank], [17, 3, 220]);

// an ace counts as 11, or as 1 where that would be too many
deal(1, 7, 5, 10, 13);
assert.strictEqual(worthOf(player), 16);
press('KeyW');
assert.strictEqual(worthOf(player), 16);
press('KeyS');
settled();

// over 21 loses the bet, the dealer drawing nothing
let bank = table.bank;
deal(10, 7, 6, 10, 12);
press('KeyW');
assert.strictEqual(settled(), 'bust');
assert.deepStrictEqual([table.bank, dealer.has.length], [bank - 20, 2]);

// blackjack is paid three to two at once
bank = table.bank;
deal(1, 7, 13, 10);
assert.strictEqual(settled(), 'blackjack');
assert.strictEqual(table.bank, bank + 30);

// insurance on the dealer's ace pays two to one
bank = table.bank;
deal(10, 1, 9, 12);
assert.strictEqual(table.look, 'insurance');
press('KeyW');
assert.strictEqual(settled(), 'dealerjack');
assert.strictEqual(table.bank, bank);

// doubled down: one card more, for twice the bet
bank = table.bank;
deal(6, 10, 5, 8, 10);
press('KeyD');
assert.strictEqual(settled(), 'win');
assert.strictEqual(table.bank, bank + 40);

// a pair split into two hands, each with its own bet
bank = table.bank;
deal(8, 10, 8, 9, 10, 13);
press('KeyA');
assert.deepStrictEqual([player.has.length, split.has.length, table.stake2], [2, 2, 20]);
press('KeyS');
assert.strictEqual(table.look, 'playing2');
press('KeyW');
if (table.look === 'playing2') press('KeyS');
settled();
assert.strictEqual(result.look, 'lose');
assert.ok(['win', 'push', 'lose', 'bust'].includes(result2.look));
page.draw();

// a card's place in a wide hand: closer together
press('Space');
page.at('send')(stock, player, 9);
assert.ok(Math.abs(player.has.at(-1).x + 96 - (player.x + 300)) < 1e-9);

// out of chips
page.at('dealOut')();
table.bank = 5;
frames(1);
assert.ok(page.at('current() === states.over'));
page.draw();
press('Space');
assert.ok(page.at('current() === states.title'));
assert.strictEqual(table.bank, 200);

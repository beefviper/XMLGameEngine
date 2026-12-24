// pyramid.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What pyramid.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [stock, waste, pairs, hand, row1, row7] = ['stock', 'waste', 'thePairs', 'hand', 'row1', 'row7'].map(page.at);
const piles = [...page.at('piles')];
const press = key => { page.tap(key); page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const middle = ({ x, y, width, height }) => [x + width / 2, y + height / 2];
const click = (thing, button = 0) => {
  page.point(...middle(thing));
  page.click(button);
  page.frame(1 / 60);
};
// Another card of the pack in the place of one: what is on top of a pile is of that rank.
const put = (pile, rank) => {
  const from = piles.find(other => other !== pile && other !== pairs && other.has.some(card => card.rank === rank));
  const [i, last] = [from.has.findIndex(card => card.rank === rank), pile.has.length - 1];
  const [one, other] = [from.has[i], pile.has[last]];
  [from.has[i], pile.has[last]] = [other, one];
  [one.x, one.y, one.look, other.x, other.y, other.look] = [other.x, other.y, other.look, one.x, one.y, one.look];
};

page.draw();
page.tap('Digit1');
page.frame(1 / 60);
page.draw();
assert.deepStrictEqual([stock.has.length, waste.has.length, row7.length], [24, 0, 7]);
assert.ok([...row1, ...row7].every(pile => pile.has.length === 1 && pile.has[0].look === 'face'));
assert.ok(hand.on === row1[0] && hand.x === row1[0].x - 4);

// covered: not taken; the way down goes to the nearest below
press('Space');
assert.deepStrictEqual([hand.look, hand.held.length], ['free', 0]);
for (let i = 0; i < 6; ++i) press('KeyS');
assert.ok(row7.includes(hand.on));

// a king goes alone
const at = row7.indexOf(hand.on);
put(row7[at], 13);
press('Space');
assert.deepStrictEqual([hand.look, pairs.has.length, row7[at].has.length], ['free', 1, 0]);
assert.ok(hand.on === pairs);

// two that make 13, by the mouse; then two that do not, which go back
const [left, right] = row7.filter(pile => pile.has.length).slice(-2);
put(left, 6);
put(right, 7);
click(left);
assert.deepStrictEqual([hand.look, hand.held.length], ['held', 1]);
page.point(300, 300);
page.frame(1 / 60);
assert.ok(hand.held[0].x + 48 === 300 && hand.held[0].y + 70 === 300);
page.draw();
click(right);
assert.deepStrictEqual([hand.look, pairs.has.length], ['free', 3]);
const [one, other] = row7.filter(pile => pile.has.length);
put(one, 2);
put(other, 3);
click(one);
click(other);
assert.deepStrictEqual([hand.look, pairs.has.length, one.has.length, other.has.length], ['free', 3, 1, 1]);

// the stock turns one, and the waste over again when it is out
const order = [...stock.has];
click(stock);
assert.ok(waste.has[0] === order.at(-1) && waste.has[0].look === 'face');
for (let i = 1; i < 24; ++i) click(stock);
assert.deepStrictEqual([stock.has.length, waste.has.length], [0, 24]);
page.draw();
click(stock);
assert.deepStrictEqual([...stock.has], order);
assert.ok(stock.has.every(card => card.look === 'back'));

// the pyramid cleared
for (const pile of piles) if (![stock, waste, pairs].includes(pile)) pile.has.length = 0;
page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();

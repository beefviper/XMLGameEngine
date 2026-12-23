// marmots.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What marmots.xml written out as a page must do: the words of the four that
// walk a map, another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [marmot, wanderers, thistles, boulders, bell, low, tally, hillside] =
  ['marmot', 'wanderers', 'thistles', 'boulders', 'bell', 'low', 'tally', 'hillside'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const tileOf = thing => [...page.at('tileUnder')(hillside, thing)];
const put = (thing, column, row) => Object.assign(thing, {
  x: column * 20 + 4, y: 20 + row * 20 + 4, velocityX: 0, velocityY: 0, walk: undefined,
});
page.draw();
assert.deepStrictEqual(tileOf(marmot), [3, 4]);

// those that wander never leave the hill, nor stand in a ledge
for (let i = 0; i < 600; ++i) {
  page.frame(1 / 60);
  for (const wanderer of wanderers) {
    const [column, row] = tileOf(wanderer);
    assert.ok(!'=L'.includes(hillside.rows[row][column]), `${column}, ${row}`);
  }
}
wanderers.forEach(wanderer => put(wanderer, 9, 4));

// over to the vine and up it, but no higher than it goes
page.key('ArrowLeft', true);
pass(0.34);
page.key('ArrowLeft', false);
assert.strictEqual(tileOf(marmot)[0], 2);
page.key('ArrowUp', true);
pass(3);
page.key('ArrowUp', false);
assert.deepStrictEqual(tileOf(marmot), [2, 0]);

// a spring goes over a thistle, touching nothing, and is not turned on the way
put(marmot, 4, 0);
page.tap('KeyT');
page.tap('KeyX');
page.tap('KeyZ');
pass(0.25);
near(assert, marmot.x, 104, 0.8);
assert.strictEqual(tally.stung, 0);
page.draw();
pass(0.3);
// it comes down among the thistles on the next tile
near(assert, marmot.x, 124, 0.01);
assert.deepStrictEqual([tally.stung, thistles[0].look, thistles[1].look], [1, 'up', 'flat']);

// off the end of the ledge it falls to the next below, told nothing
put(marmot, 7, 1);
pass(0.1);
assert.strictEqual(marmot.velocityY, 80);
assert.strictEqual(page.at("states.nap === current()"), false);
pass(2);
assert.deepStrictEqual([tileOf(marmot), marmot.velocityY], [[7, 4], 0]);

// and as the last of the boulders is flat, the bell falls onto the lowest ledge
assert.strictEqual(boulders.filter(({ look }) => look === 'flat').length, 2);
assert.strictEqual(bell.velocityY, 0);
page.key('ArrowLeft', true);
pass(0.4);
page.key('ArrowLeft', false);
put(marmot, 6, 3);
page.tap('KeyT');
page.key('ArrowRight', true);
pass(0.1);
page.key('ArrowRight', false);
assert.ok(boulders.every(({ look }) => look === 'flat'));
pass(2);
assert.deepStrictEqual([bell.y, bell.velocityY], [low[0].y - 10, 0]);
assert.ok(tally.landed > 0);

// asleep all stands still; the hill starts over from there
page.tap('KeyN');
page.draw();
page.tap('KeyR');
assert.deepStrictEqual(tileOf(marmot), [3, 4]);
assert.ok(boulders.every(({ look }) => look === 'round'));
assert.ok(thistles.every(({ look, touchable }) => look === 'up' && !touchable));

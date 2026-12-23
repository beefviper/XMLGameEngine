// parcels.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What parcels.xml written out as a page must do: the words of crates, arranged
// another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [cart, parcels, tally, count, lamp] = ['cart', 'parcels', 'tally', 'count', 'lamp'].map(page.at);
const play = (...moves) => {
  for (const move of moves) {
    page.key(move, true);
    page.frame(1 / 60);
    page.key(move, false);
  }
};
const [up, down, left, right, back] = ['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyZ'];
const played = name => page.at(`scene === scenes.${name}`);
page.draw();

// everything after a step is done only if it was made
play(left, left);
assert.strictEqual(tally.steps, 1);
assert.deepStrictEqual(page.takeSounds(), ['roll']);

// the fifth step of the first floor is late already, told once
play(right, up, down);
assert.strictEqual(count.look, 'calm');
play(up);
page.frame(1 / 60);
assert.strictEqual(count.look, 'hurry');

// taken back: the steps, not where the lamp has swung to
const swung = lamp.x;
play(back, back, back, back, back);
assert.strictEqual(tally.steps, 0);
near(assert, lamp.x, swung + 5 * 2);

// two pushes end the first floor; the last takes nothing back into it
play(right, right);
assert.ok(played('attic'));
assert.deepStrictEqual([tally.steps, tally.pushes, parcels.length], [0, 2, 2]);
near(assert, lamp.x, 100);
play(back);
assert.ok(played('attic'));

// a pushed one against the floor's end stays
play(up);
assert.deepStrictEqual([cart.row, parcels[0].row, tally.steps], [2, 1, 0]);

// too many steps for this floor
for (let i = 0; i < 6; ++i) play(left, right);
assert.ok(page.at('current() === states.working'));
play(left);
page.frame(1 / 60);
assert.ok(page.at('current() === states.done'));
play('Space');
assert.ok(played('cellar'));
assert.deepStrictEqual([tally.steps, count.look], [0, 'calm']);

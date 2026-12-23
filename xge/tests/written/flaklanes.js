// flaklanes.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Flak Lanes written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [gun1, gun2, fliers, biplanes, shell1s, shell2s, status, outcome] =
  ['gun1', 'gun2', 'fliers', 'biplanes', 'shell1s', 'shell2s', 'status', 'outcome'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
page.draw();
page.tap('Digit1');
pass(0.5);

// each turns a gun of its own
page.tap('KeyA');
page.tap('ArrowRight');
assert.deepStrictEqual([gun1.heading, gun2.heading], [315, 45]);

// a shell goes where the gun points, two at a time
for (let i = 0; i < 3; ++i) page.tap('KeyW');
page.tap('ArrowUp');
assert.deepStrictEqual([shell1s.length, shell2s.length], [2, 1]);
const slant = 360 * Math.SQRT1_2;
near(assert, shell1s[0].velocityX, -slant, 0.01);
near(assert, shell1s[0].velocityY, -slant, 0.01);
near(assert, shell2s[0].velocityX, slant, 0.01);
page.draw();
pass(3);
assert.deepStrictEqual([shell1s.length, shell2s.length], [0, 0]);

// what a shell meets is a point to whose shell it was
page.tap('KeyS');
page.tap('KeyW');
const biplane = biplanes[0];
Object.assign(gun1, { score: 0 });
Object.assign(gun2, { score: 0 });
for (const flier of fliers) flier.visible = flier === biplane;
Object.assign(biplane, { x: 300, y: 60 });
Object.assign(shell1s[0], { x: 316, y: 85 });
pass(0.1);
assert.deepStrictEqual([gun1.score, gun2.score, biplane.visible, shell1s.length], [1, 0, false, 0]);

// and it is back before long
pass(1.6);
assert.strictEqual(biplane.visible, true);

// round from one side to the other
Object.assign(biplane, { x: page.at('windowWidth') - 1, velocityX: 150 });
pass(0.1);
assert.ok(biplane.x < 0);

// the time runs out: who has more, or a draw
for (const [mine, theirs, look] of [[4, 2, 'orange'], [2, 4, 'white'], [3, 3, 'draw']]) {
  Object.assign(gun1, { score: mine });
  Object.assign(gun2, { score: theirs });
  status.time = 0;
  page.frame(1 / 60);
  assert.strictEqual(page.at('current() === states.over'), true);
  assert.strictEqual(outcome.look, look);
  page.draw();
  gun1.heading = 45;
  page.tap('Space');
  assert.deepStrictEqual([gun1.score, gun1.heading, status.time], [0, 0, 120]);
  pass(0.5);
  if (page.at('current() === states.title')) page.tap('Digit1');
}

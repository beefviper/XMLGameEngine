// tinrow.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Tin Row written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [targets, bell, status, sight] = ['targets', 'bell', 'status', 'sight'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
  page.frame(1 / 60);
};

// a shot at one that all but stands still, so far from its middle
const shootAt = (thing, off = 0) => {
  thing.velocityX = 0.01;
  page.point(thing.x + 24 + off, thing.y + 24);
  page.click(0);
  pass(0.1);
};

page.draw();
assert.strictEqual(state(), 'title');
start();
page.draw();
assert.strictEqual(state(), 'playing');
assert.strictEqual(status.shells, 6);

// odd shelves slide right and the even one left, and come in again at the other side
assert.deepStrictEqual([0, 6, 12].map(first => targets[first].velocityX), [90, -90, 90]);
pass(3);
assert.ok(targets.every(({ x }) => x > -48 - 2 && x < 800 + 2));
for (const row of [0, 6, 12]) {
  const places = [...targets.slice(row, row + 6)].map(({ x }) => x).sort((a, b) => a - b);
  for (let i = 1; i < 6; ++i) near(assert, places[i] - places[i - 1], 141, 3);
}

// each shelf pays its own, and up to 10 more the nearer the middle
start();
shootAt(targets[8]);
near(assert, status.score, 30, 0.01);
assert.ok(!targets[8].visible);
shootAt(targets[1], 15);
near(assert, status.score, 47, 0.01);
shootAt(targets[13]);
near(assert, status.score, 87, 0.01);
assert.strictEqual(status.shells, 3);
page.draw();

// the bell crosses now and then, and pays the most
start();
assert.ok(!bell.visible);
pass(9.1);
assert.ok(bell.visible);
bell.x = 300;
shootAt(bell);
near(assert, status.score, 60, 0.01);
assert.ok(!bell.visible);

// a rack knocked down is set up again, with 100 more
start();
for (const target of targets) target.visible = false;
page.frame(1 / 60);
assert.deepStrictEqual([status.racks, status.score, targets.every(({ visible }) => visible)], [1, 100, true]);

// after the sixtieth shot it is over, and none is left to fire
start();
sight.x = 380;
sight.y = 100;
status.shots = 59;
page.takeSounds();
page.tap('Space');
assert.deepStrictEqual([status.shots, page.takeSounds().includes('shot')], [60, true]);
page.tap('Space');
assert.strictEqual(status.shots, 60);
pass(0.2);
assert.strictEqual(state(), 'over');
page.draw();
page.tap('Space');
assert.deepStrictEqual([state(), status.shots], ['title', 0]);

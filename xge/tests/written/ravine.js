// ravine.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Ravine written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [explorer, status, ropes, fruit] = ['explorer', 'status', '[first1, second1, third1]', 'fruit.flat()'].map(page.at);
const [first] = ropes;
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
};
// run off the cliff at the rope as it comes, and catch it
const catchFirst = () => {
  start();
  page.key('KeyD', true);
  while (explorer.x < 92) page.frame(1 / 60);
  page.tap('Space');
  while (!explorer.hanging) page.frame(1 / 60);
  page.key('KeyD', false);
};

page.draw();
assert.strictEqual(state(), 'title');
start();
page.draw();

// a rope is 35 degrees out after a quarter of its time, straight again after half
pass(0.6);
near(assert, first.heading, 35, 0.01);
pass(0.6);
near(assert, first.heading, 0, 0.01);
pass(0.6);
near(assert, first.heading, -35, 0.01);
// and its top stays where it hangs
near(assert, page.at('hingeOf')(first).x, 204, 1e-6);
near(assert, page.at('hingeOf')(first).y, 60, 1e-6);

// caught, the explorer goes round the top of the rope with it
catchFirst();
assert.strictEqual(explorer.hanging, 1);
const reach = () => Math.hypot(explorer.x + 12 - 204, explorer.y + 16 - 60);
const far = reach();
for (let i = 0; i < 90; ++i) {
  page.frame(1 / 60);
  near(assert, reach(), far, 1e-6);
}
page.draw();

// let go, it flies off as fast as the knot went, and that rope does not take it again
while (!(explorer.velocityX > 200)) page.frame(1 / 60);
const speed = explorer.velocityX;
page.tap('Space');
pass(0.1);
assert.deepStrictEqual([explorer.hanging, explorer.velocityX], [0, speed]);

// missed, it falls into the river, and a life is gone
start();
Object.assign(explorer, { x: 140, y: 380 });
pass(1);
assert.strictEqual(state(), 'fallen');
page.draw();
pass(1.6);
assert.deepStrictEqual([state(), status.lives, explorer.x, explorer.y], ['playing', 2, 40, 268]);

// fruit is 100
Object.assign(explorer, { x: 256, y: 150 });
pass(0.3);
assert.deepStrictEqual([status.score, fruit.filter(one => one.visible).length], [100, 2]);

// the far cliff is what is left of the bonus, and it all starts over
start();
pass(1.05);
Object.assign(explorer, { x: 560, y: 260 });
pass(0.3);
assert.deepStrictEqual([state(), status.score, status.crossings], ['crossed', 980, 1]);
pass(2.1);
assert.deepStrictEqual([state(), status.bonus, explorer.x], ['playing', 1000, 40]);

// into a cliff's face: down it
start();
Object.assign(explorer, { x: 490, y: 320, velocityX: 120 });
explorer.wantedX = 120;
pass(0.1);
assert.ok(explorer.x <= 496.001 && explorer.y > 320);

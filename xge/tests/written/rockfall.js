// rockfall.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Rockfall written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [cart, rocks, boulders, pebbles, burrs, shots, chips, ground, wrecks] =
  ['cart', 'rocks', 'boulders', 'pebbles', 'burrs', 'shots', 'chips', 'ground', 'wrecks'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
// all of it far above, but what a check is about
const clear = () => {
  for (const thing of [...rocks, ...burrs]) Object.assign(thing, { y: -100000, velocityX: 0 });
  page.at('despawnAll(chips)');
  page.at('despawnAll(shots)');
};
const above = thing => thing.y < 0 && thing.y >= -2400;
page.draw();

// four of each and two burrs, above the screen, each over a place of its own
assert.deepStrictEqual([boulders.length, pebbles.length, burrs.length], [4, 4, 2]);
assert.deepStrictEqual([...boulders].map(boulder => boulder.x), [50, 230, 410, 590]);
assert.deepStrictEqual([...pebbles].map(pebble => pebble.x), [140, 320, 500, 680]);
assert.ok([...rocks, ...burrs].every(above));
page.tap('Digit1');

// a pebble that lands costs half its worth, never below nothing, and starts over
clear();
cart.score = 25;
Object.assign(pebbles[2], { x: 100, y: ground.y - 17, velocityY: 150 });
page.frame(1 / 30);
assert.strictEqual(cart.score, 15);
near(assert, pebbles[2].x, 500, 5); // on its way again already
assert.ok(above(pebbles[2]));
cart.score = 5;
Object.assign(pebbles[2], { x: 100, y: ground.y - 17, velocityY: 150 });
page.frame(1 / 30);
assert.strictEqual(cart.score, 0);

// one shot at a time; a boulder it hits breaks in two where it was
clear();
page.tap('Space');
page.tap('Space');
assert.strictEqual(shots.length, 1);
const boulder = boulders[1];
Object.assign(boulder, { x: cart.x + 10, y: 300, velocityY: 60 });
Object.assign(shots[0], { x: boulder.x + 17, y: 340 });
pass(0.1);
assert.deepStrictEqual([cart.score, cart.peak, chips.length, shots.length], [10, 10, 2, 0]);
near(assert, boulder.x, 230, 15);
assert.ok(chips[0].y > 300 && chips[0].y < 330 && above(boulder));

// a pebble does not
clear();
page.tap('Space');
Object.assign(pebbles[0], { x: cart.x + 20, y: 300, velocityY: 120 });
Object.assign(shots[0], { x: pebbles[0].x + 7, y: 322 });
pass(0.1);
assert.deepStrictEqual([cart.score, chips.length], [30, 0]);

// a burr that lands takes the cart, and once its dust has settled the rest is gone
clear();
Object.assign(burrs[0], { x: 50, y: ground.y - 21, velocityY: 150 });
Object.assign(page.at('makeChip()'), { x: 600, y: 100 });
page.frame(1 / 30);
assert.deepStrictEqual([cart.visible, wrecks.length, cart.lives], [false, 1, 4]);
page.draw();
pass(1.3);
assert.deepStrictEqual([cart.visible, cart.lives, chips.length], [true, 3, 0]);
assert.ok([...rocks, ...burrs].every(above));

// a thousand is a cart to spare
cart.score = 1010;
page.frame(1 / 60);
assert.deepStrictEqual([cart.lives, cart.spare], [4, 2000]);

// the last one ends it
cart.lives = 0;
page.frame(1 / 60);
assert.strictEqual(page.at('current() === states.over'), true);
page.draw();
page.tap('Space');
assert.deepStrictEqual([cart.lives, cart.score, cart.spare], [4, 0, 1000]);

// left alone, the title plays the demo
pass(20);
assert.strictEqual(page.at('demoPlaying'), true);
assert.ok(cart.peak > 0);
page.draw();

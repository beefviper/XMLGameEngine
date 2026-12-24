// scaffold.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Scaffold written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [builder, goat, tyres, embers, first, floor, best] = ['builder', 'goat', 'tyres', 'embers', 'first', 'floor', 'best'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const hold = (key, seconds) => {
  page.key(key, true);
  pass(seconds);
  page.key(key, false);
};
// a game with no tyres but those the test makes
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
  goat.wait = 1e9;
  goat.timers[0].left = 1e9;
  pass(0.1);
};
const roll = told => Object.assign(page.at('makeTyre')(), told);

page.draw();
assert.strictEqual(state(), 'title');
start();
page.draw();
assert.strictEqual(state(), 'playing');

// the planks slope half a pixel a piece, down to their open ends
assert.deepStrictEqual([first[0].y, first[44].y - first[0].y, floor[40].y], [548, 22, 650]);

// the builder walks up a sloping one a piece at a time, and jumps 44
const { y } = builder;
hold('KeyD', 2);
assert.ok(builder.x > 350 && builder.y < y - 4 && builder.grounded);
const ground = builder.y;
page.tap('Space');
let top = ground;
for (let i = 0; i < 60; ++i) {
  page.frame(1 / 60);
  top = Math.min(top, builder.y);
}
near(assert, ground - top, 44, 1.5);
assert.ok(builder.grounded);

// up a ladder, lined up with it, let go partway, off at its top and down again
builder.x = 505;
hold('KeyW', 0.4);
assert.deepStrictEqual([builder.x, builder.climbing], [508, true]);
const hung = builder.y;
pass(0.3);
assert.strictEqual(builder.y, hung);
hold('KeyW', 0.7);
assert.ok(!builder.climbing);
near(assert, builder.y + 32, 564, 1);
hold('KeyS', 1);
near(assert, builder.y + 32, 652, 2);

// an unlucky tyre goes down a ladder and rolls on the other way; a lucky one rolls past
start();
let tyre = roll({ x: 440, y: 130, luck: 0 });
pass(2.5);
assert.deepStrictEqual([tyre.look, tyre.velocityX], ['rolling', -150]);
assert.ok(tyre.y > 220);
start();
tyre = roll({ x: 440, y: 130, luck: 1 });
pass(1);
assert.deepStrictEqual([tyre.look, tyre.velocityX], ['rolling', 150]);
assert.ok(tyre.y < 170);

// likelier with the builder lower down and near
builder.x = tyre.x;
page.frame(1 / 60);
near(assert, tyre.chance, 0.8);
builder.x = tyre.x - 300;
page.frame(1 / 60);
near(assert, tyre.chance, 0.2);

// a tyre in the brazier lets out an ember, and an unlucky ember climbs
start();
roll({ x: 40, y: 638, velocityX: -150 });
pass(0.5);
assert.deepStrictEqual([tyres.length, embers.length], [0, 1]);
Object.assign(embers[0], { x: 480, y: 625, velocityX: 60, luck: 0 });
embers[0].timers[0].left = 1e9;
pass(0.6);
assert.strictEqual(embers[0].look, 'climbing');
page.draw();
pass(1.6);
assert.deepStrictEqual([embers[0].look, embers[0].velocityX], ['burning', 60]);
assert.ok(embers[0].y < 550);

// jumped over it is 100
start();
Object.assign(builder, { x: 400, y: 610 });
pass(0.5);
roll({ x: 443, y: 631, velocityX: -150, luck: 0.9 });
page.tap('Space');
pass(1);
assert.deepStrictEqual([builder.score, builder.lives], [100, 3]);

// met with the wrench it is smashed for 300, without it a life is gone
start();
Object.assign(builder, { x: 100, y: 290 });
pass(0.3);
assert.deepStrictEqual([builder.wrench, builder.look], [1, 'wrench']);
roll({ x: builder.x + 60, y: 330, velocityX: -150 });
pass(0.5);
assert.deepStrictEqual([builder.score, builder.lives, tyres.length], [300, 3, 0]);
page.draw();
pass(9);
assert.deepStrictEqual([builder.wrench, builder.look], [0, 'plain']);
roll({ x: builder.x + 60, y: 330, velocityX: -150 });
pass(0.5);
assert.strictEqual(state(), 'fallen');
page.draw();
pass(2.5);
assert.deepStrictEqual([state(), builder.lives, builder.x, tyres.length], ['playing', 2, 100, 0]);

// reaching the kitten is what is left of the bonus, the third time it wins
start();
goat.wait = 2.8;
for (const rescues of [1, 2, 3]) {
  Object.assign(builder, { x: 330, y: 50 });
  pass(0.1);
  hold('KeyA', 0.2);
  assert.strictEqual(builder.rescues, rescues);
}
near(assert, goat.wait, 1, 1e-6);
assert.deepStrictEqual([state(), page.at('message').look, best.score], ['over', 'won', builder.score]);
assert.ok(builder.score >= 14000);
page.tap('Space');
assert.deepStrictEqual([state(), builder.rescues, goat.wait], ['title', 0, 2.8]);

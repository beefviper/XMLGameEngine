// prismfall.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What prismfall written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [lens, pylons, comet, shards, pace, beams] =
  ['lens', 'pylons', 'comet', 'shards', 'pace', 'beams'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const beat = 36; // frames, to begin with
const letters = pylon => [...pylon.picture.rows.join('')].filter(letter => letter !== '.').length;

assert.strictEqual(shards.length, 36);
assert.deepStrictEqual([0, 9, 18, 27].map(i => shards[i].worth), [40, 25, 15, 15]);
page.draw();

// the lattice stands still until its picture changes, and then goes all the way at once
page.tap('Digit1');
page.at("shards.forEach(shard => { shard.timers.forEach(timer => { timer.left = Infinity; }); })");
const from = shards[0].x;
frames(beat - 2);
assert.strictEqual(shards[0].x, from);
frames(2);
near(assert, shards[0].x, from + 36 * 0.6, 0.7);
assert.ok(shards.every(shard => shard.shown === 1));

// a beam breaks one, which leaves a flash, and is gone itself
const [target] = shards.slice(-9);
const put = { x: target.x + target.width / 2 - lens.width / 2 };
lens.x = put.x;
pylons.forEach(pylon => { pylon.visible = false; });
page.tap('Space');
assert.strictEqual(beams.length, 1);
page.tap('Space');
assert.strictEqual(beams.length, 1);
for (let i = 0; i < 60 && beams.length; ++i) page.frame(1 / 60);
assert.strictEqual(shards.filter(shard => !shard.visible).length, 1);
assert.strictEqual(lens.score, 15);
assert.strictEqual(page.at('flashes.length'), 1);
frames(15);
assert.strictEqual(page.at('flashes.length'), 0);
pylons.forEach(pylon => { pylon.visible = true; });

// at the side of the window the whole block turns once, back inside and a step down
const top = shards[0].y;
const right = () => Math.max(...shards.map(shard => shard.x + shard.width));
let farthest = 0;
for (let i = 0; i < 30 * beat && shards[0].y === top; ++i) {
  page.frame(1 / 60);
  farthest = Math.max(farthest, right());
}
near(assert, shards[0].y, top + 12, 1e-6);
assert.ok(farthest <= 960);
assert.ok(shards.every(shard => shard.velocityX === -36));
assert.ok(shards.every(shard => Math.abs((shard.y - top - 12) % 60) < 1e-6));

// a beam takes a piece out of a pylon, another goes deeper at the same place
const [pylon] = pylons;
page.draw();
const whole = pylon.picture;
const shootAt = () => {
  lens.x = pylon.x + 8 - lens.width / 2;
  page.tap('Space');
  for (let i = 0; i < 60 && beams.length; ++i) page.frame(1 / 60);
};
shootAt();
const once = letters(pylon);
assert.strictEqual(pylon.picture.scale, 1);
assert.ok(once < letters({ picture: whole }) * 16);
assert.strictEqual(pylons[1].picture, whole);
page.draw();
shootAt();
assert.ok(letters(pylon) < once);

// the fewer there are, the faster they go
shards.slice(18).forEach(shard => { shard.visible = false; });
page.frame(1 / 60);
near(assert, pace.beat, 0.48, 1e-6);
near(assert, Math.abs(shards[0].velocityX), 45, 1e-6);
assert.strictEqual(pace.next, 9);

// a spark on the lens costs one, and it is back a second later
page.at('sparks.length = 0; const spark = makeSpark(); spark.x = lens.x + lens.width / 2 - 4; spark.y = lens.y - 20; changed = true');
for (let i = 0; i < 30 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'cracked');
assert.strictEqual(lens.visible, false);
page.draw();
frames(62);
assert.strictEqual(state(), 'playing');
assert.strictEqual(lens.visible, true);
assert.strictEqual(lens.lives, 2);

// what is out of play has not landed; what is in play has
shards[27].y = 480;
page.frame(1 / 60);
assert.strictEqual(state(), 'playing');
shards[0].y = 480;
page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();

// a new game mends it all
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.strictEqual(pylon.picture, whole);
assert.ok(shards.every(shard => shard.visible && shard.velocityX === 36));
assert.strictEqual(pace.beat, 0.6);
assert.strictEqual(comet.visible, false);

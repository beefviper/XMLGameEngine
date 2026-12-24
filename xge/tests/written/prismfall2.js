// prismfall2.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What prismfall2 written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [lens, pylons, shards, beams, flashes] = ['lens', 'pylons', 'shards', 'beams', 'flashes'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };

// the drawing and the recordings are in the page, without what is hidden of it
assert.ok(page.html.includes('<svg hidden id="prismsheet" xmlns="http://www.w3.org/2000/svg"'));
assert.ok(!page.html.includes('backdrop'));
for (const file of ['beam.mp3', 'shatter.ogg', 'crack.wav']) assert.ok(page.html.includes(`<audio id="${file}" src="data:audio/`));

// a part of it is as big as it is shown, a last pixel for what is left over
assert.deepStrictEqual([lens.width, lens.height], [49, 41]);
assert.deepStrictEqual([0, 9, 18].map(i => [shards[i].animation.frames[1].x, shards[i].animation.frames[1].y]), [[34, 66], [130, 66], [34, 98]]);
page.draw();

// the block goes on evenly, and turns where it meets the side
page.tap('Digit1');
page.at('shards.forEach(shard => { shard.timers.forEach(timer => { timer.left = Infinity; }); })');
const from = shards[0].x;
frames(30);
near(assert, shards[0].x, from + 30, 1.01);
const top = shards[0].y;
for (let i = 0; i < 600 && shards[0].y === top; ++i) page.frame(1 / 60);
near(assert, shards[0].y, top + 12);
assert.ok(shards.every(shard => shard.velocityX === -60));
near(assert, shards[8].x + shards[8].width, 960, 1.01);

// a beam breaks one, with four pictures left behind for a moment
pylons.forEach(pylon => { pylon.visible = false; });
lens.x = shards[31].x + shards[31].width / 2 - lens.width / 2;
page.takeSounds();
page.tap('Space');
for (let i = 0; i < 60 && beams.length; ++i) page.frame(1 / 60);
assert.strictEqual(shards.filter(shard => !shard.visible).length, 1);
assert.deepStrictEqual(page.takeSounds(), ['beam', 'shatter']);
assert.strictEqual(flashes.length, 1);
frames(22);
assert.strictEqual(flashes.length, 0);

// one that strikes a pylon takes a piece out of it
const [pylon] = pylons;
pylon.visible = true;
const whole = pylon.picture;
lens.x = pylon.x + 10 - lens.width / 2;
page.tap('Space');
for (let i = 0; i < 60 && beams.length; ++i) page.frame(1 / 60);
assert.notStrictEqual(pylon.picture, whole);
assert.strictEqual(pylon.picture.rows.length, 48);
page.draw();

// a spark on the lens: it breaks where it was, and is back after a second
page.at('const spark = makeSpark(); spark.x = lens.x + 10; spark.y = lens.y - 40; changed = true');
for (let i = 0; i < 30 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'cracked');
assert.strictEqual(lens.visible, false);
page.draw();
frames(70);
assert.strictEqual(state(), 'playing');
assert.strictEqual(lens.visible, true);

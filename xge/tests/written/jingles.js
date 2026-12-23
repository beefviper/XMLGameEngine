// jingles.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What jingles.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [sleigh, brass1, brass2, tin1, sounds] = ['sleigh', 'brass1', 'brass2', 'tin1', 'sounds'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const heard = name => sounds[name].tones?.length ?? 0;
const clock = seconds => page.at(`speakers.currentTime = ${seconds}`);
page.draw();

// nothing is heard before a key, then the tune goes round without a gap
pass(0.1);
assert.strictEqual(heard('carol'), 0);
page.tap('ArrowUp');
page.frame(1 / 60);
assert.strictEqual(heard('carol'), 3);
near(assert, sounds.carol.ends, 1); // as long as its longest part
clock(0.8);
page.frame(1 / 60);
assert.strictEqual(sounds.carol.ends, 1);
clock(0.95);
page.frame(1 / 60);
assert.strictEqual(sounds.carol.ends, 2);

// what the group of all of them does, done by one
assert.deepStrictEqual([brass1.heading, brass2.heading, tin1.heading], [90, 0, 90]);

// what each pair does itself
page.tap('KeyB');
page.tap('KeyT');
assert.deepStrictEqual([brass1.rung, brass2.rung, tin1.rung], [1, 0, 2]);
assert.deepStrictEqual(page.takeSounds(), ['bell', 'bell']);

// a bell comes up, falls to where it holds, and lets go
const loudness = page.at('loudnessAlong(1, 0.5, sounds.bell)');
const at = seconds => loudness[Math.round(seconds * (loudness.length - 1))];
assert.strictEqual(loudness[0], 0);
near(assert, at(0.05), 0.25, 0.01);
near(assert, at(0.1), 0.5, 0.01);
near(assert, at(0.3), 0.375, 0.01);
near(assert, at(0.7), 0.25, 0.01);
near(assert, at(0.9), 0.125, 0.01);
near(assert, at(1), 0);

// the right starts the drone, the left ends it
assert.strictEqual(heard('drone'), 0);
Object.assign(sleigh, { x: 359, velocityX: 200 });
pass(0.05);
assert.ok(heard('drone') > 0 && sleigh.velocityX === -200);
Object.assign(sleigh, { x: 1, velocityX: -200 });
pass(0.05);
assert.strictEqual(heard('drone'), 0);

// the other screen has its own tune, once
page.tap('Space');
page.frame(1 / 60);
assert.deepStrictEqual(page.takeSounds().filter(name => name !== 'drone'), ['fanfare']);
assert.strictEqual(heard('carol'), 0);
page.draw();
page.tap('Space');
page.frame(1 / 60);
assert.strictEqual(heard('carol'), 3);

// from the start they point where they did, and no drone goes on
Object.assign(sleigh, { x: 359, velocityX: 200 });
pass(0.05);
page.tap('KeyR');
page.frame(1 / 60);
assert.deepStrictEqual([brass2.heading, brass1.rung, tin1.rung, heard('drone')], [90, 0, 0, 0]);

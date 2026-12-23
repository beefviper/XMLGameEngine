// junkstorm.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Junk Storm written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [player, fuel, cover, junk, zaps, drips, wrecks] =
  ['player', 'fuel', 'cover', 'junk', 'zaps', 'drips', 'wrecks'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const there = () => [...junk].filter(piece => piece.visible);
const wave = () => page.at('wave.name');
const quiet = () => { for (const piece of junk) piece.timers = []; };
// a zap right under a piece, that has it a few frames later
const zap = piece => {
  page.at('despawnAll(zaps)');
  const shot = page.at('makeZap()');
  player.x = piece.x + piece.width / 2 - 18;
  shot.y = piece.y + piece.height + 1;
  for (let i = 0; i < 5 && zaps.includes(shot); ++i) page.frame(1 / 60);
};

// eight bolts go across, and come back in at the other side
page.draw();
page.tap('Digit1');
quiet();
assert.deepStrictEqual([wave(), there().length, player.lives], ['wave1', 8, 3]);
assert.deepStrictEqual([junk[0].x, junk[0].y, junk[0].velocityX, junk[0].velocityY], [40, 80, 120, 0]);
junk[3].x = 635;
pass(0.2);
assert.ok(junk[3].x < 0);

// the fuel runs down, whole seconds, and the cover with it
assert.strictEqual(fuel.level, 45);
pass(4.9);
assert.strictEqual(fuel.level, 40);
near(assert, cover.x, page.at('barleft') + 360 * 40 / 45);

// a bolt is worth twenty, and the last one brings the cans, ten a second left
zap(there()[0]);
assert.deepStrictEqual([player.score, there().length], [20, 7]);
for (let i = 0; i < 6; ++i) zap(there()[0]);
player.score = 0;
fuel.timers[0].left = 12.5;
zap(there()[0]);
assert.deepStrictEqual([wave(), player.score, fuel.level], ['wave2', 20 + 130, 45]);

// the cans look and go as cans do, in the places of the bolts
const [can] = there();
quiet();
assert.deepStrictEqual([there().length, can.look, can.width, can.height], [8, 'wave2', 24, 21]);
assert.deepStrictEqual([can.velocityX, can.velocityY], [120, 60]);
player.score = 0;
zap(can);
assert.strictEqual(player.score, 30);

// a drip bursts the tug: the fuel stands till it is back, filled again
page.at('despawnAll(drips)');
Object.assign(page.at('makeDrip()'), { x: player.x + 16, y: player.y - 4 });
pass(0.1);
assert.deepStrictEqual([player.visible, wrecks.length, drips.length], [false, 1, 0]);
pass(1.2);
assert.deepStrictEqual([player.visible, player.lives, fuel.level], [true, 2, 45]);

// out of fuel is a tug lost too, once
fuel.timers[0].left = 0.05;
pass(0.1);
assert.deepStrictEqual([player.visible, fuel.level], [false, 0]);
pass(1.3);
assert.deepStrictEqual([player.visible, player.lives, fuel.level], [true, 1, 45]);

// paused, the fuel stands too
page.tap('Pause');
const { left } = fuel.timers[0];
pass(2);
page.draw();
assert.strictEqual(fuel.timers[0].left, left);
page.tap('Pause');

// the eighth wave is the last
page.at("enterWave('wave8')");
assert.deepStrictEqual([junk[7].x, junk[7].y, junk[7].velocityX, junk[7].velocityY], [600, 150, 240, 120]);
for (const piece of junk) piece.visible = false;
page.frame(1 / 60);
assert.strictEqual(page.at('message.look'), 'won');
page.draw();
page.tap('Space');
assert.deepStrictEqual([wave(), player.lives, player.score, fuel.level], ['wave1', 3, 0, 45]);

// the last tug lost ends it
page.tap('Digit1');
player.lives = 1;
fuel.timers[0].left = 0.05;
pass(1.5);
assert.strictEqual(page.at('message.look'), 'lost');

// left alone, the title plays the demo
page.tap('Space');
pass(20);
assert.strictEqual(page.at('demoPlaying'), true);
assert.ok(player.score > 0);
page.draw();

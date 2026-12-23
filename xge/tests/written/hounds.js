// hounds.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What hounds.xml written out as a page must do: the words of skyshield, arranged
// another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [closer, farther, kite, fox, gun, wire, string, darts, tally] =
  ['closer', 'farther', 'kite', 'fox', 'gun', 'wire', 'string', 'darts', 'tally'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const there = list => [...list].filter(thing => thing.visible).length;
const apart = (one, other) => Math.hypot(one.x + one.width / 2 - other.x - other.width / 2, one.y + one.height / 2 - other.y - other.height / 2);
page.draw();

// at noon two run and the kite is up on its string
assert.deepStrictEqual([there(closer), there(farther), kite.visible], [2, 0, true]);
assert.deepStrictEqual([string.ends()[0] === fox, string.ends()[1] === kite], [true, true]);
pass(0.1);
near(assert, Math.hypot(closer[0].velocityX, closer[0].velocityY), 60);
assert.ok(closer[0].heading > 90 && closer[0].heading < 180);

// one near enough stops there
Object.assign(closer[0], { x: 192, y: 120 });
pass(0.65);
near(assert, apart(closer[0], fox), 40, 0.01);
near(assert, closer[0].velocityY, 0, 0.01);

// the gun turns to the nearest and shoots at it; the second dart is on the wire
closer[0].x = 380;
closer[1].x = 100;
closer[1].y = 100;
pass(0.2);
assert.strictEqual(darts.length, 1);
near(assert, darts[0].velocityX ** 2 + darts[0].velocityY ** 2, 150 ** 2, 1e-3);
assert.ok(gun.heading > 250 && gun.heading < 290);
assert.strictEqual(wire.ends()[1], undefined);
page.at('makeDart()');
assert.strictEqual(wire.ends()[1], darts[1]);
page.at('despawn(darts, darts[0])');
assert.strictEqual(wire.ends()[1], darts[0]);
page.at('makeDart()');
assert.deepStrictEqual([...darts].map(dart => dart.number), [2, 1]);

// a dart takes a hound back to where it began, but not at a corner of its square
page.at('despawnAll(darts); makeDart()');
closer[1].visible = false;
Object.assign(closer[0], { x: 300, y: 60, velocityX: 0, velocityY: 0, heading: 0 });
const [dart] = darts;
closer[0].timers = [];
// (its picture is in the middle of a square with room for it at any heading)
const [left, top] = [300 + (closer[0].width - 12) / 2, 60 + (closer[0].height - 20) / 2];
Object.assign(dart, { x: left - 1, y: top - 10, velocityX: 0, velocityY: 60 });
pass(0.15);
assert.strictEqual(tally.hit, 0);
pass(0.1);
assert.deepStrictEqual([tally.hit, closer[0].x, closer[0].heading, darts.includes(dart)], [1, 20, 90, false]);

// at dusk the others come out, faster, and the kite is down
pass(8);
assert.deepStrictEqual([there(closer), there(farther), kite.visible], [2, 3, false]);
near(assert, Math.max(...[...farther].map(hound => Math.hypot(hound.velocityX, hound.velocityY))), 80, 30);

page.tap('KeyR');
assert.deepStrictEqual([there(farther), kite.visible, tally.hit, darts.length, gun.heading], [0, true, 0, 0, 0]);
page.draw();

// hose.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What hose.xml written out as a page must do: the words of embers, arranged
// another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [hose, bee, drops, seeds, puffs, clouds] = ['hose', 'bee', 'drops', 'seeds', 'puffs', 'clouds'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const squirt = () => { page.key('Space', true); page.key('Space', false); };
page.draw();

// from its top, going as a drop does by itself; three at most, the fourth unheard
squirt();
near(assert, drops[0].x + 2, hose.x + 8);
near(assert, drops[0].y, hose.y);
near(assert, drops[0].velocityY, -300);
squirt();
squirt();
squirt();
assert.strictEqual(drops.length, 3);
assert.deepStrictEqual(page.takeSounds(), ['squirt', 'squirt', 'squirt']);

// gone at the top, so there may be others
pass(0.95);
assert.strictEqual(drops.length, 0);

// a seed from the middle of the bee, each second; none are left when one lands
pass(0.1);
assert.strictEqual(seeds.length, 1);
near(assert, seeds[0].x + 4, bee.x + 10, 5);
pass(1);
assert.strictEqual(seeds.length, 2);
seeds[0].y = 291;
pass(0.05);
assert.strictEqual(seeds.length, 0);

// the bee has turned round on its own clock
pass(0.5);
near(assert, bee.velocityX, -50);

// a hit takes both away and leaves a puff there, which flickers and goes
page.at('makeSeed()');
squirt();
Object.assign(seeds[0], { x: 100, y: 200 });
Object.assign(drops[0], { x: 102, y: 209 });
page.frame(1 / 60);
assert.deepStrictEqual([drops.length, seeds.length, puffs.length, hose.hits], [0, 0, 1, 1]);
near(assert, puffs[0].x + 6, 104);
const wide = () => page.at('pictureOf(puffs[0]) === pictures.wide');
assert.ok(wide());
pass(0.12);
assert.ok(!wide());
pass(0.5);
assert.strictEqual(puffs.length, 0);

// one cloud, as the state sends it
pass(1);
assert.strictEqual(clouds.length, 1);
near(assert, clouds[0].y, 140);
assert.ok(clouds[0].velocityX >= 20 && clouds[0].velocityX <= 90);

// started over, nothing made is left
page.key('KeyR', true);
page.frame(1 / 60);
assert.deepStrictEqual([seeds.length, clouds.length, hose.hits], [0, 0, 0]);

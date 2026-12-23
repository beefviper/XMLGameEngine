// owls.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What owls.xml written out as a page must do: the words of coralkeep, arranged
// another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [owls, lamp, sky, stones, pebbles, smokes, count] = ['owls', 'lamp', 'sky', 'stones', 'pebbles', 'smokes', 'count'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const flying = () => [...owls].filter(owl => owl.visible);
page.draw();

// each gun shoots its own, the way it is turned, one at a time
page.tap('KeyA');
page.tap('KeyA');
page.tap('KeyB');
assert.deepStrictEqual([stones.length, pebbles.length], [1, 1]);
near(assert, stones[0].velocityX, 200, 1e-3);
near(assert, stones[0].x + 5, 80);
near(assert, stones[0].y + 5, 108);
near(assert, pebbles[0].velocityY, 200, 1e-3);
near(assert, pebbles[0].y + 2, 40);
page.at('despawnAll(stones)');
pass(1.7);
assert.deepStrictEqual([stones.length, pebbles.length], [0, 0]);

// an owl at the lamp puts it out, until the smoke has gone up
assert.strictEqual(flying().length, 1);
owls[0].x = 51;
pass(0.05);
assert.deepStrictEqual([owls[0].visible, lamp.visible, smokes.length], [false, false, 1]);
pass(0.6);
assert.strictEqual(lamp.visible, false);
pass(0.1);
assert.deepStrictEqual([lamp.visible, smokes.length], [true, 0]);

// three down: the next night, another sky, two owls at once and quicker
assert.deepStrictEqual([sky.look, sky.height], ['night1', 40]);
count.hit = 3;
page.tap('KeyA');
page.frame(1 / 60);
assert.deepStrictEqual([sky.look, sky.height, count.hit, flying().length, stones.length], ['night2', 60, 0, 0, 0]);
pass(1.55);
assert.strictEqual(flying().length, 2);
near(assert, owls[1].velocityX, -200);

// a stone takes one
page.at('makeStone()');
Object.assign(stones[0], { x: owls[0].x - 11, y: owls[0].y + 5, velocityX: 200, velocityY: 0 });
owls[1].x = 300;
page.frame(1 / 60);
assert.deepStrictEqual([flying().length, stones.length, count.hit], [1, 0, 1]);

page.tap('KeyR');
assert.deepStrictEqual([sky.look, flying().length, count.hit], ['night1', 0, 0]);
page.draw();

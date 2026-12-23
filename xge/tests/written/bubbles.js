// bubbles.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What bubbles.xml written out as a page must do: the words of rockfall,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [bubbles, crab, fish] = ['bubbles', 'crab', 'fish'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
page.draw();
const places = () => [...bubbles].map(bubble => [bubble.x, bubble.y]);
assert.deepStrictEqual(places(), [[60, 200], [160, 200], [260, 200], [60, 240], [160, 240], [260, 240]]);
assert.ok([...bubbles].every(bubble => bubble.velocityX === 0 && bubble.velocityY >= -90 && bubble.velocityY <= -30));

// at the top the last one of the second row is back in its own place
const last = bubbles[5];
Object.assign(last, { y: 1, velocityY: -60 });
page.frame(1 / 30);
assert.strictEqual(last.x, 260);
near(assert, last.y, 240, 3); // on its way up again already
assert.ok(last.velocityY >= -90 && last.velocityY <= -30);

// one the fish has is out of play, and the crab steps aside
const popped = bubbles[1];
Object.assign(popped, { x: fish.x + 5, y: fish.y + 13, velocityY: -60 });
page.frame(1 / 30);
assert.deepStrictEqual([popped.visible, fish.popped, crab.x], [false, 3, 35]);
pass(2);
assert.deepStrictEqual([popped.visible, popped.x], [true, 160]);
assert.ok(popped.y > 150);

page.key('ArrowLeft', true);
pass(0.5);
page.key('ArrowLeft', false);
near(assert, fish.x, 80);
page.tap('KeyR');
assert.deepStrictEqual(places()[4], [160, 240]);
assert.deepStrictEqual([fish.x, fish.popped, crab.x], [180, 0, 20]);
page.draw();

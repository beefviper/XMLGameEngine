// kettles.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What kettles.xml written out as a page must do: the words of junkstorm,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [cup, flies, kettle, flame, clock, steams, tally] =
  ['cup', 'flies', 'kettle', 'flame', 'clock', 'steams', 'tally'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
page.draw();

// the kitchen's cup and its flies
assert.deepStrictEqual([cup.x, cup.y], [30, 200]);
assert.deepStrictEqual([...flies].map(fly => [fly.x, fly.y, fly.velocityX, fly.velocityY, fly.width]),
  [[20, 40, 60, 0, 8], [150, 60, 60, 0, 8], [300, 80, 60, 0, 8]]);

// the clock counts down to the kettle's boiling, again and again
assert.deepStrictEqual([kettle.boil, clock.words()], [3, '3']);
pass(1);
assert.strictEqual(kettle.boil, 2);
pass(1.5);
assert.deepStrictEqual([kettle.boil, flame.y, tally.boiled], [1, 269, 0]);
pass(0.6);
assert.deepStrictEqual([kettle.boil, tally.boiled, steams.length], [3, 1, 1]);

// started again it takes its whole time
pass(1.5);
page.tap('KeyK');
assert.strictEqual(kettle.boil, 3);
pass(2.9);
assert.strictEqual(tally.boiled, 1);
pass(0.2);
assert.strictEqual(tally.boiled, 2);

// a puff takes a fly; with none left it is the pantry
for (const fly of flies) Object.assign(fly, { x: 196, y: 100, velocityX: 0 });
pass(1.5);
assert.deepStrictEqual([tally.steamed, page.at('scene.name')], [3, 'pantry']);
assert.deepStrictEqual([cup.x, cup.y], [340, 220]);
assert.deepStrictEqual([flies[0].visible, flies[0].look, flies[0].width], [true, 'pantry', 12]);
near(assert, flies[0].velocityX / flies[0].velocityY, -40 / 30);

page.tap('KeyR');
assert.deepStrictEqual([cup.x, flies[0].width, tally.steamed, kettle.boil, flame.y], [30, 8, 0, 3, 270]);
page.draw();

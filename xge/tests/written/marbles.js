// marbles.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What marbles.xml written out as a page must do: the words of cueball,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [light, still, boulder, crate1, crate2, post, things] =
  ['light', 'still', 'boulder', 'crate1', 'crate2', 'post', 'theThings'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const roll = (thing, x, y, across, down) => Object.assign(thing, { x, y, velocityX: across, velocityY: down });
const clear = () => things.forEach((thing, index) => roll(thing, 5 + 50 * index, 270, 0, 0));

// a group's drag and mass are its inner groups' too, unless they say their own
assert.deepStrictEqual([light.drag, light.mass], [4, 1]);
assert.deepStrictEqual([boulder.drag, boulder.mass], [1, 3]);
assert.deepStrictEqual([crate1.drag, crate1.mass], [4, 2]);
page.draw();

// what they carry by their masses: a light one bounces back off a heavy one
clear();
roll(light, 100, 100, 200, 0);
roll(boulder, 125, 90, 0, 0);
frames(3);
near(assert, light.velocityX, -100, 2);
near(assert, boulder.velocityX, 100, 5);
assert.strictEqual(light.knocks, 1);

// square things, keeping half the bounce: what they carry is the same after
clear();
roll(crate1, 40, 150, 120, 0);
roll(crate2, 70, 156, 0, 0);
frames(5);
const kept = 0.5 ** (5 / 60 / 4);
near(assert, crate1.velocityX, 30 * kept);
near(assert, crate2.velocityX, 90 * kept);

// a round one against the side of a square one goes straight back
clear();
roll(light, 150, 145, 120, 0);
frames(8);
near(assert, light.velocityY, 0);
assert.ok(light.velocityX < -110);

// against its corner, aside; past the corner, not at all, though their boxes meet
clear();
roll(light, post.x - 40, post.y - 17, 200, 0);
frames(12);
assert.ok(light.velocityY < -50, 'turned up off the corner');
clear();
roll(light, post.x - 18, post.y - 18, 10, -10);
frames(2);
near(assert, light.velocityX, 10, 0.1);

// two that lie one in the other are put apart, the light one further
clear();
roll(light, 100, 100, 10, 0);
roll(boulder, 110, 90, 0, 0);
frames(1);
const apart = boulder.x + 20 - (light.x + 10);
near(assert, apart, 30, 0.2);
assert.ok(100 - light.x > 2 * (boulder.x - 110));

// off a side of the window
clear();
roll(still, 375, 100, 120, 30);
frames(5);
assert.ok(still.velocityX < 0 && still.velocityY > 0);

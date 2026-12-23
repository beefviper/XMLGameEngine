// tiers.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What tiers.xml written out as a page must do: the words of brickbat,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [tally, tiers, red, deep, blue, plain, steps, bat, ball, dart] =
  ['tally', 'tiers', 'redTiers', 'deep', 'blueDeep', 'plain', 'steps', 'bat', 'ball', 'dart'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const left = things => things.filter(thing => thing.visible).length;
const serve = (thing, x, y, across, down) => Object.assign(thing, { x, y, velocityX: across, velocityY: down });

// a group in a group in a group takes what it does not say from those around it
assert.deepStrictEqual([red.length, blue.length, plain.length, deep.length, tiers.length], [4, 4, 2, 6, 10]);
assert.deepStrictEqual([red[3].x, red[3].y, red[3].height, red[3].worth], [105, 20, 8, 1]);
assert.deepStrictEqual([blue[3].x, blue[3].y, blue[3].width, blue[3].height, blue[3].worth], [225, 48, 20, 6, 20]);
assert.deepStrictEqual([plain[1].x, plain[1].y, plain[1].color], [225, 80, 'grey']);

// rows below one another at the right, one of its own color
assert.deepStrictEqual(Array.from(steps, step => [step.x, step.y]), [[265, 120], [265, 135], [265, 150]]);
assert.deepStrictEqual(Array.from(steps, step => step.looks.up.color), ['white', 'orange', 'white']);
near(assert, bat.y, 182);
page.draw();

// the outer rules run, then each inner group's own
serve(dart, 5, 190, 0, 0);
serve(ball, plain[0].x + 5, plain[0].y + 12, 0, -70);
frames(6);
assert.deepStrictEqual([tally.hits, tally.worth, left(plain)], [1, 1, 1]);
serve(ball, blue[3].x + 5, blue[3].y + 10, 0, -70);
frames(6);
assert.deepStrictEqual([tally.hits, tally.worth, left(blue)], [2, 121, 3]);
serve(dart, red[1].x + 5, red[1].y + 12, 0, -90);
serve(ball, 150, 100, 0, 0);
frames(6);
assert.deepStrictEqual([tally.hits, tally.worth], [3, 121]);

// the dart went too and few enough are left: all of it is back in that frame, the
// dart where it starts
assert.strictEqual(tally.refills, 1);
assert.strictEqual(left(tiers), 10);
assert.strictEqual(dart.visible, true);
near(assert, dart.y, 150, 6);

// every side turns the ball, and the turns are counted
serve(ball, 150, 3, 0, -70);
frames(5);
assert.strictEqual(ball.turns, 1);
assert.ok(ball.velocityY > 0);

// a smaller look is touched where it now is
serve(ball, steps[1].x - 8, steps[1].y + 2, 50, 0);
frames(5);
assert.strictEqual(steps[1].look, 'down');
assert.deepStrictEqual([steps[1].x, steps[1].width, steps[1].height], [265, 12, 4]);
assert.strictEqual(steps[0].look, 'up');
near(assert, ball.velocityX, -50);

// a group in the middle started again, and nothing around it
serve(dart, 5, 190, 0, 0);
serve(ball, 150, 100, 0, 0);
for (const tier of tiers) tier.visible = false;
page.tap('KeyR');
assert.strictEqual(left(deep), 6);
assert.strictEqual(left(red), 0);
assert.strictEqual(steps[1].width, 30);

// the mouse both ways
page.point(100, 50);
assert.deepStrictEqual([bat.x, bat.y], [80, 47]);
page.point(0, 199);
assert.deepStrictEqual([bat.x, bat.y], [0, 194]);
page.draw();

// lilyrun.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What lilyrun written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const [duckling, lilyrow3, lilyrow6, logrow5, carrow9, nests] = ['duckling', 'lilyrow3', 'lilyrow6', 'logrow5', 'carrow9', 'nests'].map(page.at);
page.draw();
page.tap('Digit1');
frames(1);
const start = { x: duckling.x, y: duckling.y };
const put = (thing, right = 0, down = 0) => {
  Object.assign(duckling, { x: thing.x + right, y: thing.y + down });
  page.at('newcomers').add(duckling);
};

// it rides a lily pad
put(lilyrow6[1], 10);
frames(1);
const gap = duckling.x - lilyrow6[1].x;
frames(30);
assert.ok(duckling.visible);
near(assert, duckling.x - lilyrow6[1].x, gap);

// the next row up goes the other way; it hops as it goes
page.tap('ArrowUp');
assert.strictEqual(duckling.y, lilyrow6[1].y - 48);
put(logrow5[1], 10);
frames(1);
const at = duckling.x;
frames(30);
near(assert, duckling.x, at + 30, 0.1);

// two hops in a frame are the later one
put(logrow5[1], 10);
const { x, y } = duckling;
page.at('ducklingLeft')(duckling);
page.at('ducklingUp')(duckling);
assert.deepStrictEqual([duckling.x, duckling.y], [x, y - 48]);

// a dive takes it down with it
put(lilyrow3[2], 20);
for (let i = 0; i < 300 && duckling.visible; ++i) frames(1);
assert.strictEqual(lilyrow3[2].look, 'under');
assert.deepStrictEqual([duckling.visible, duckling.lives], [false, 3]);
page.draw();
frames(140);
assert.deepStrictEqual([duckling.visible, duckling.lives], [true, 2]);

// the water between the logs drowns it, and a car runs it over
put(logrow5[0], logrow5[0].width + 30);
page.takeSounds();
frames(1);
assert.strictEqual(duckling.visible, false);
assert.ok(page.takeSounds().includes('splash'));
frames(140);
duckling.lives = 3;
put(carrow9[0]);
frames(2);
assert.strictEqual(duckling.visible, false);
assert.ok(page.takeSounds().includes('squash'));
frames(140);

// a nest is home, once
duckling.lives = 3;
put(nests[2], 4, 4);
frames(1);
assert.deepStrictEqual([duckling.homes, duckling.x, duckling.y, duckling.lives], [1, start.x, start.y, 3]);
assert.ok(duckling.score > 100);
put(nests[2], 4, 4);
frames(1);
assert.deepStrictEqual([duckling.homes, duckling.visible], [1, false]);
assert.strictEqual(state(), 'playing');

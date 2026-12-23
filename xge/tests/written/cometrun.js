// cometrun.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What cometrun written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [rocket1, rocket2, comets, clock, winner] = ['rocket1', 'rocket2', 'comets', 'clock', 'winner'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const start = () => {
  page.tap('Digit1');
  frames(1);
};

// eight comets to a row, a window and one of them apart in all
assert.strictEqual(comets.length, 96);
near(assert, comets[1].x - comets[0].x, 101);
assert.deepStrictEqual([comets[8].y, comets[8].velocityX], [82, -150]);
assert.deepStrictEqual([rocket1.width, rocket1.height], [15, 21]);
page.draw();

// each flies by its own keys, and stops at the bottom
start();
assert.strictEqual(state(), 'playing');
near(assert, rocket1.x, 192.5);
page.key('KeyW', true);
frames(20);
near(assert, rocket1.y, 519);
near(assert, rocket2.y, 569);
page.key('KeyW', false);
page.key('ArrowDown', true);
frames(60);
near(assert, rocket2.y, 579);
page.key('ArrowDown', false);

// a comet beside the nose, over the shoulder, does not touch it; one at the nose does
const comet = comets[88];
Object.assign(rocket1, { x: 192.5, y: 450 });
Object.assign(comet, { x: 189, y: 448, velocityX: 6 });
frames(1);
near(assert, rocket1.y, 450);
Object.assign(comet, { x: 192, y: 448 });
frames(1);
near(assert, rocket1.y, 569);
assert.ok(page.takeSounds().includes('smash'));

// off the top is a point, and back for another run
rocket1.y = 1;
page.key('KeyW', true);
frames(1);
assert.strictEqual(rocket1.score, 1);
near(assert, rocket1.y, 569, 3);
page.key('KeyW', false);

// the clock runs down in a minute, and the most runs win
clock.y = 599.9;
frames(2);
assert.strictEqual(state(), 'over');
assert.strictEqual(winner.look, 'player1');
page.draw();

// again from the start, the comets too
page.tap('Space');
start();
assert.deepStrictEqual([rocket1.score, winner.look], [0, 'draw']);
near(assert, comets[88].x, -1);
near(assert, clock.y, 1 / 6);

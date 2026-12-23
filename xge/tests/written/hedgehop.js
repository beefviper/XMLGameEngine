// hedgehop.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What hedgehop written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const [hedgehog1, hedgehog2, lane1, lane10, clock, winner] = ['hedgehog1', 'hedgehog2', 'lane1', 'lane10', 'clock', 'winner'].map(page.at);
page.draw();

// a press is one hop, and none is made out of the window
page.tap('Digit1');
frames(1);
page.key('KeyW', true);
frames(30);
page.key('KeyW', false);
assert.deepStrictEqual([hedgehog1.y, hedgehog2.y], [509, 559]);
page.takeSounds();
page.tap('ArrowDown');
frames(1);
assert.strictEqual(hedgehog2.y, 559);
assert.deepStrictEqual(page.takeSounds(), []);

// one that is hit is back a lane, once a car
page.tap('KeyS');
frames(1);
Object.assign(lane10[0], { x: hedgehog1.x + 40, velocityX: -60 });
page.tap('KeyW');
page.takeSounds();
frames(30);
assert.strictEqual(hedgehog1.y, 559);
assert.deepStrictEqual(page.takeSounds(), ['hit']);

// across is a point, and back to the start
hedgehog1.y = 59;
for (const car of lane1) car.x = 600;
page.tap('KeyW');
frames(1);
assert.strictEqual(hedgehog1.score, 1);
assert.deepStrictEqual([hedgehog1.x, hedgehog1.y], [184, 559]);

// two minutes, then who crossed more often has won
assert.strictEqual(clock.words(), '119');
hedgehog2.score = 2;
frames(120 * 60);
assert.strictEqual(state(), 'over');
assert.strictEqual(winner.look, 'player2');
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.strictEqual(hedgehog2.score, 0);

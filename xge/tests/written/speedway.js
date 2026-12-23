// speedway.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What speedway written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const [p1, cpu1, cpu2, winner] = ['p1', 'cpu1', 'cpu2', 'winner'].map(page.at);
const put = values => Object.assign(p1, { velocityX: 0, velocityY: 0, ...values });
const speed = () => Math.hypot(p1.velocityX, p1.velocityY);
page.draw();

// the grid stands for a moment, once
page.tap('Digit1');
assert.strictEqual(state(), 'playing');
pass(0.1);
assert.strictEqual(state(), 'ready');
assert.strictEqual(cpu1.velocityX, 0);
pass(1.6);
assert.strictEqual(state(), 'playing');
pass(0.7);
assert.strictEqual(state(), 'playing');

// a computer's car goes round its lane at its speed, facing the way it goes
near(assert, Math.hypot(cpu1.velocityX, cpu1.velocityY), 204, 0.1);
near(assert, cpu1.heading, 135, 0.01);
const lap = 1200 + 4 * Math.hypot(60, 60) + 240;
pass(lap / 204 + 0.2);
assert.strictEqual(cpu1.lap, 2);
assert.strictEqual(cpu2.lap, 2);

// out of the way from here on
for (const car of [cpu1, cpu2]) Object.assign(car, { x: 700, y: 90, onPath: { path: { speed: 0.01, steps: [{ x: 1, y: 0 }] }, step: 0, left: { x: 1, y: 0 } } });

// on the tarmac it nears its top speed the way it points, and slower on the grass
put({ x: 200, y: 400, heading: 90 });
page.key('KeyW', true);
pass(1.2);
near(assert, p1.velocityX, 504 * 0.38 / Math.LN2 * (1 - 0.5 ** (1.2 / 0.38)), 1);
put({ x: 200, y: 90, heading: 90 });
pass(1.2);
near(assert, p1.velocityX, 504 * 0.14 / Math.LN2, 1);
page.key('KeyW', false);

// sideways it soon stops on the tarmac, and slides on the oil
put({ x: 200, y: 410, heading: 0, velocityX: 100 });
pass(0.1);
assert.ok(speed() < 15);
put({ x: 355, y: 450, heading: 0, velocityX: 100 });
pass(0.1);
assert.ok(speed() > 80);

// a lap is all four gates in turn, not the finish line alone
const over = (x, y, velocityX, velocityY) => { put({ x, y, velocityX, velocityY, heading: velocityX ? 90 : 0 }); pass(0.1); };
over(370, 170, 200, 0);
assert.deepStrictEqual([p1.lap, p1.next], [1, 2]);
over(650, 305, 0, 200);
over(395, 420, 200, 0);
over(120, 305, 0, 200);
assert.strictEqual(p1.next, 1);
page.takeSounds();
over(370, 170, 200, 0);
assert.deepStrictEqual([p1.lap, p1.next], [2, 2]);
assert.ok(page.takeSounds().includes('lap'));

// past three laps it has won; again it all stands on the grid
p1.lap = 4;
pass(0.05);
assert.strictEqual(state(), 'over');
assert.strictEqual(winner.look, 'p1');
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.deepStrictEqual([p1.lap, cpu1.lap, cpu1.x], [1, 1, 510]);
page.tap('Digit1');
pass(0.1);
assert.strictEqual(state(), 'ready');

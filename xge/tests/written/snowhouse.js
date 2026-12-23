// snowhouse.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What snowhouse written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const [pim, house, door, fish, thermometer, message] = ['pim', 'house', 'door', 'fish', 'thermometer', 'message'].map(page.at);
const [row1, row2, sinkers, shivers] = ['theRow1', 'row2', 'sinkers', 'shivers'].map(page.at);
const blocks = () => house.filter(block => block.visible).length;
const under = (row, x) => row.forEach((floe, index) => { floe.x = x - 60 + index * 300; });
page.draw();

// a hop onto white ice turns its row blue and lays a block; the floe takes Pim along
page.tap('Digit1');
frames(1);
under(row1, pim.x);
page.takeSounds();
page.tap('KeyS');
assert.deepStrictEqual(page.takeSounds(), ['jump']);
page.tap('KeyS');
assert.deepStrictEqual(page.takeSounds(), []);
frames(22);
near(assert, pim.y, 170, 0.01);
assert.deepStrictEqual(page.takeSounds(), ['block']);
assert.ok(row1.every(floe => floe.look === 'blue') && row2.every(floe => floe.look === 'white'));
assert.deepStrictEqual([pim.score, blocks()], [10, 1]);
const beside = pim.x - row1[0].x;
frames(60);
near(assert, pim.x - row1[0].x, beside, 0.01);

// taken past the side of the window Pim is held there
row1.forEach(floe => { floe.x = 0; });
pim.x = 760;
row1[0].x = 700;
frames(30);
assert.strictEqual(pim.x, 776);
assert.strictEqual(pim.lives, 4);

// into the water: it sinks, and the next is on the shore with a life less
row1.forEach(floe => { floe.x = 0; });
page.key('KeyA', true);
frames(2);
page.key('KeyA', false);
assert.strictEqual(pim.visible, false);
assert.strictEqual(sinkers.length, 1);
frames(80);
assert.deepStrictEqual([pim.visible, pim.x, pim.y, pim.lives, pim.score], [true, 110, 80, 3, 10]);
assert.strictEqual(sinkers.length, 0);

// a fish is a bonus, and is back in its time
Object.assign(fish, { x: pim.x, y: pim.y });
frames(1);
assert.deepStrictEqual([pim.score, fish.visible], [210, false]);
frames(12 * 60);
assert.strictEqual(fish.visible, true);

// out of warmth it freezes
thermometer.degrees = 0;
frames(2);
assert.strictEqual(shivers.length, 1);
frames(90);
assert.deepStrictEqual([pim.lives, thermometer.degrees > 40], [2, true]);

// four blue rows are white again, fifteen blocks are a house, and its door is the way to the next night
pim.blue = 4;
frames(1);
assert.ok(row1.every(floe => floe.look === 'white'));
pim.blocks = 15;
frames(1);
assert.strictEqual(door.visible, true);
const score = pim.score + thermometer.degrees * 10;
pim.x = 540;
page.key('KeyD', true);
frames(30);
page.key('KeyD', false);
assert.deepStrictEqual([pim.nights, pim.score, pim.blocks, blocks(), door.visible], [1, score, 0, 0, false]);
near(assert, row1[0].velocityX, 72 * 1.4, 0.01);

// three nights and it is home; the space bar starts again
pim.nights = 3;
frames(1);
assert.strictEqual(state(), 'over');
assert.strictEqual(message.look, 'won');
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.deepStrictEqual([pim.nights, pim.lives, row1[0].velocityX], [0, 4, 72]);

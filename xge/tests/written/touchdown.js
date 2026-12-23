// touchdown.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Touchdown written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [pod, status, wrecked, message, scraps, pad3] = ['pod', 'status', 'wrecked', 'message', 'scraps', 'pad3'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const until = (wanted, frames = 600) => { for (let i = 0; i < frames && !wanted(); ++i) page.frame(1 / 60); assert.ok(wanted()); };
const fly = numbers => Object.assign(pod, { velocityX: 0, velocityY: 0, heading: 0 }, numbers);
const overPad = () => ({ x: pad3.x + 5, y: 440 });

page.draw();
page.tap('Digit1');
assert.strictEqual(state(), 'playing');

// it starts somewhere at the top, falling and drifting to the right
assert.ok(pod.x >= 40 && pod.x <= 300 && pod.velocityX >= 30 && pod.velocityX <= 72);
fly({ x: 300, y: 100 });
pass(0.5);
near(assert, pod.velocityY, 18, 0.01);

// turned a quarter, the engine pushes it sideways and burns 60 a second
page.key('KeyD', true);
pass(0.5);
page.key('KeyD', false);
near(assert, pod.heading, 90, 0.01);
const { fuel } = pod;
fly({ x: 300, y: 100, heading: 90 });
page.key('KeyW', true);
pass(0.5);
near(assert, pod.velocityX, 54, 0.01);
near(assert, fuel - pod.fuel, 30, 0.01);

// with nothing left to burn it falls, however long the key is down
fly({ x: 300, y: 100 });
pod.fuel = 0;
pass(0.5);
near(assert, pod.velocityY, 18, 0.01);
assert.strictEqual(pod.fuel, 0);
page.key('KeyW', false);
pod.fuel = 1000;

// slowly and upright on a pad: its points, standing still, then the next one
fly({ ...overPad(), velocityY: 40 });
until(() => state() === 'landed');
assert.deepStrictEqual([message.look, status.score, pod.velocityY], ['soft', 150, 0]);
const { y } = pod;
pass(1);
assert.strictEqual(pod.y, y);
until(() => state() === 'playing');
page.frame(1 / 60);
assert.ok(pod.y < 60 && pod.landed === 0);
assert.strictEqual(pod.fuel, 1000);

// a key held when it lands turns nothing until it is let go and pressed again
fly({ x: pad3.x + 5, y: y - 1, velocityY: 60 });
page.key('KeyA', true);
until(() => state() === 'landed');
until(() => state() === 'playing');
pass(0.2);
assert.strictEqual(pod.heading, 0);
page.key('KeyA', false);

// faster, still upright: half the points and a hundred of its fuel
fly({ ...overPad(), velocityY: 90 });
until(() => state() === 'landed');
assert.deepStrictEqual([message.look, status.score, pod.fuel], ['hard', 375, 900]);
until(() => state() === 'playing');
pass(0.1);

// leaning too far it breaks into four, each thrown its own way
fly({ ...overPad(), velocityY: 20, heading: 40 });
until(() => !pod.visible);
assert.strictEqual(scraps.length, 4);
assert.deepStrictEqual([...scraps].map(scrap => scrap.velocityX), [-96, 84, -36, 48]);
page.frame(1 / 60);
assert.ok(wrecked.visible);
assert.strictEqual(pod.fuel, 700);
until(() => pod.visible);
assert.strictEqual(scraps.length, 0);
assert.strictEqual(pod.fuel, 700);

// a wreck with the last of the fuel ends the game
pod.fuel = 150;
fly({ ...overPad(), velocityY: 200 });
until(() => state() === 'over');
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.deepStrictEqual([status.score, status.fuel, pod.fuel], [0, 1000, 1000]);

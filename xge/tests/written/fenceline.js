// fenceline.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Fenceline written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [marker, field, wisp, hunter, rover, status] = ['marker', 'field', 'wisp', 'hunter', 'rover', 'status'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const hold = (key, seconds) => {
  page.key(key, true);
  pass(seconds);
  page.key(key, false);
};
// a new game, the wisp and the sparks standing still
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
  pass(0.05);
  for (const spark of [hunter, rover]) spark.walk.speed = 0;
  wisp.velocityX = 0;
  wisp.velocityY = 0;
  page.draw();
};

page.draw();
assert.strictEqual(state(), 'title');

// along the fence it stops at the corner, and is safe there
start();
const middle = () => page.at('placeIn(field, marker)');
hold('KeyA', 3);
near(assert, middle().x, 0, 0.01);
near(assert, middle().y, 383, 0.01);
assert.strictEqual(marker.heading, 270);
assert.strictEqual(marker.drawing, 0);

// off it into the open it draws, and meeting the fence again claims the side
// without the wisp
hold('KeyW', 1);
near(assert, middle().y, 263, 0.01);
page.key('KeyD', true);
pass(1);
assert.strictEqual(marker.drawing, 1);
page.draw();
pass(3.1);
page.key('KeyD', false);
assert.strictEqual(marker.drawing, 0);
assert.strictEqual(field.claimed, 31);
assert.strictEqual(status.score, 3100);
assert.strictEqual(field.parts.length, 1);
page.draw();

// the wisp comes back off the new fence, and stays in the open
wisp.y = field.y + 263 - wisp.height - 3;
wisp.velocityY = 70;
pass(0.2);
assert.strictEqual(wisp.velocityY, -70);
assert(wisp.y + wisp.height <= field.y + 263);

// standing still out drawing the fuse burns along the line and catches it
start();
hold('KeyW', 0.5);
near(assert, middle().y, 323, 0.01);
pass(0.5);
near(assert, marker.burnt, 30, 0.01);
page.draw();
hold('KeyW', 0.1);
assert.strictEqual(marker.burnt, 0);
pass(1.3);
assert.strictEqual(state(), 'caught');
pass(1.6);
assert.strictEqual(state(), 'playing');
assert.strictEqual(status.lives, 2);
assert.strictEqual(marker.drawing, 0);

// the wisp on a line being drawn catches who draws it
start();
hold('KeyW', 0.5);
wisp.x = marker.x - 10;
wisp.y = marker.y - 30;
pass(0.05);
assert.strictEqual(state(), 'caught');

// a spark goes the shortest way to it
start();
hold('KeyD', 3);
hold('KeyW', 1);
Object.assign(hunter, { x: 11, y: 43, going: undefined });
hunter.walk.speed = 80;
pass(1);
assert.strictEqual(hunter.going, 'right');

// three quarters of it claimed: the next one, with faster sparks
start();
wisp.x = field.x + 200;
wisp.y = field.y + 20;
hold('KeyA', 3);
page.key('KeyW', true);
while (middle().y > 85) page.frame(1 / 60);
page.key('KeyW', false);
hold('KeyD', 4.2);
assert.strictEqual(field.claimed, 77);
assert.strictEqual(state(), 'cleared');
pass(2.1);
assert.strictEqual(state(), 'playing');
assert.strictEqual(field.claimed, 0);
assert.strictEqual(status.speed, 95);
page.draw();

// the recorded demo plays by itself
page.at('newGame')();
pass(10.5);
assert.strictEqual(page.at('demoPlaying'), true);
pass(25);
page.draw();

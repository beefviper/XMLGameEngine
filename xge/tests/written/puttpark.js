// puttpark.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Putt Park written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [ball, arrow, card, cup] = ['ball', 'arrow', 'card', 'cup'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const hole = () => page.at('hole.number');
const roll = (x, y, velocityX, velocityY) => Object.assign(ball, { x: x - 5, y: y - 5, velocityX, velocityY });
page.draw();
page.tap('Digit1');

// on the first tee, the arrow about its middle and ready
pass(0.1);
near(assert, ball.x, 145, 0.001);
near(assert, ball.y, 295, 0.001);
near(assert, arrow.x + arrow.width / 2, 150, 0.001);
assert.strictEqual(arrow.look, 'ready');
page.draw();

// the longer the bar is held, the harder the putt, up to a hundred
arrow.heading = 60;
page.key('Space', true);
pass(0.25);
near(assert, arrow.power, 30, 0.01);
pass(1);
assert.strictEqual(arrow.power, 100);
page.key('Space', false);
near(assert, ball.velocityX, 600 * Math.sin(Math.PI / 3), 0.001);
near(assert, ball.velocityY, -300, 0.001);
assert.deepStrictEqual([card.strokes, arrow.look, arrow.power], [1, 'waiting', 0]);

// nothing more can be done until it lies still again
page.key('Space', true);
page.key('KeyA', true);
pass(0.2);
page.key('KeyA', false);
page.key('Space', false);
assert.deepStrictEqual([card.strokes, arrow.power, arrow.heading], [1, 0, 60]);
roll(400, 300, 30, 10);
pass(4);
assert.deepStrictEqual([ball.velocityX, ball.velocityY, arrow.look], [0, 0, 'ready']);
near(assert, arrow.x + arrow.width / 2, ball.x + 5, 0.001);
page.key('KeyA', true);
pass(0.5);
page.key('KeyA', false);
near(assert, arrow.heading, 0, 0.01);

// off a level wall with eight tenths of its speed
roll(400, 370, 0, 100);
for (let i = 0; i < 60 && ball.velocityY > 0; ++i) page.frame(1 / 60);
near(assert, ball.velocityY, -0.8 * 100 * 0.5 ** (0.25 / 0.96), 3);
near(assert, ball.velocityX, 0, 0.5);

// too fast it runs across the hole; slowly it drops, and the next is played
roll(cup.x - 30, cup.y + 8, 400, 0);
pass(0.2);
assert.strictEqual(hole(), 1);
card.strokes = 2;
roll(cup.x - 30, cup.y + 8, 120, 0);
pass(1);
assert.deepStrictEqual([hole(), card.total, card.strokes, card.sunk, card.hole], [2, 2, 0, 1, 2]);
near(assert, ball.y, 175, 0.001);

// a wall at half a quarter turn sends it down
roll(500, 170, 200, 0);
for (let i = 0; i < 60 && ball.velocityY < 50; ++i) page.frame(1 / 60);
near(assert, ball.velocityY / Math.hypot(ball.velocityX, ball.velocityY), 1, 0.05);
page.draw();

// on the third a post kicks it off faster than it came
roll(cup.x - 30, cup.y + 8, 120, 0);
pass(1);
assert.strictEqual(hole(), 3);
roll(330, 330, 100, 0);
let came = 0;
for (let i = 0; i < 60 && ball.velocityX > 0; ++i) {
  came = ball.velocityX;
  page.frame(1 / 60);
}
near(assert, ball.velocityX, -1.3 * came, 3);

// the sixth sunk is the last
for (let played = 3; played <= 6; ++played) {
  assert.strictEqual(hole(), played);
  roll(cup.x - 12, cup.y + 8, 60, 0);
  pass(1);
}
assert.ok(page.at('states.over === current()'));
page.draw();
page.tap('Space');
page.frame(1 / 60);
assert.deepStrictEqual([hole(), card.total, card.sunk], [1, 0, 0]);

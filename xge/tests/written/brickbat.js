// brickbat.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What brickbat written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [wall, magenta, gold, peach, player, ball, status, message] =
  ['wall', 'magentaWall', 'goldWall', 'peachWall', 'player', 'ball', 'status', 'message'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const left = () => wall.filter(brick => brick.visible).length;
const serve = (x, y, across, down) => Object.assign(ball, { x, y, velocityX: across, velocityY: down });

// four colors, two rows of each, in the middle
assert.strictEqual(wall.length, 112);
near(assert, wall[0].x, 28);
near(assert, 640 - wall[13].x - wall[13].width, 28);
near(assert, gold[0].y, 110 + 2 * 18);
near(assert, peach[27].y, 110 + 7 * 18);
page.draw();

// each line of help in the middle of its own width
const [first, second] = ['help1', 'help2'].map(page.at);
near(assert, first.x + first.width / 2, 320);
near(assert, second.x + second.width / 2, 320);
near(assert, second.y - first.y, 40);

// the number of balls ends as far from the right as the score starts from the left
page.tap('Digit1');
page.draw();
assert.strictEqual(state(), 'playing');
const balls = page.at('balls');
near(assert, balls.x + balls.width, 600);

// a brick is worth its color, goes, and is not there to be hit again
serve(peach[14].x + 10, peach[14].y + 30, 0, -240);
frames(5);
assert.strictEqual(left(), 111);
assert.strictEqual(peach[14].visible, false);
assert.strictEqual(status.score, 1);
near(assert, ball.velocityY, 240);
assert.deepStrictEqual(page.takeSounds(), ['peach']);
page.key('KeyA', true);
frames(1);
assert.ok(player.x < 288);
page.key('KeyA', false);
serve(peach[14].x + 10, peach[14].y + 20, 0, -240);
frames(6);
assert.strictEqual(peach[0].visible, false);
assert.strictEqual(status.score, 2);

// the first brick at the back makes the ball faster, once
serve(magenta[0].x + 10, magenta[0].y - 14, 0, 240);
frames(2);
assert.strictEqual(status.score, 9);
near(assert, ball.velocityY, -300);
serve(gold[27].x + 45, gold[27].y, -240, 0);
frames(2);
assert.strictEqual(status.score, 14);
near(assert, ball.velocityX, 240);

// so do the fourth and the twelfth hit of the bat
serve(player.x + 27, 640, 0, 240);
ball.hits = 2;
frames(3);
assert.strictEqual(ball.hits, 3);
near(assert, Math.hypot(ball.velocityX, ball.velocityY), 240);
serve(player.x + 27, 640, 0, 240);
frames(3);
near(assert, Math.hypot(ball.velocityX, ball.velocityY), 300);

// through to the top: half a bat
assert.strictEqual(player.width, 64);
serve(300, 5, 0, -240);
frames(3);
assert.strictEqual(player.look, 'half');
assert.strictEqual(player.width, 32);

// the mouse holds the bat by its middle, all of it in the window
page.point(200, 300);
near(assert, player.x, 184);
page.point(639, 300);
near(assert, player.x, 608);
page.key('KeyA', true);
frames(1);
page.key('KeyA', false);
near(assert, player.x, 600);
page.point(639, 100);
near(assert, player.x, 600);

// a ball lost costs one, and the next has hit nothing
serve(300, 705, 0, 240);
frames(4);
assert.strictEqual(status.balls, 2);
assert.strictEqual(ball.hits, 0);
assert.ok(Math.abs(ball.y - 355) < 20);

// paused, nothing moves, not for the mouse either
page.tap('Pause');
const { x, y } = ball;
page.point(100, 300);
frames(10);
assert.strictEqual(state(), 'paused');
assert.deepStrictEqual([ball.x, ball.y], [x, y]);
near(assert, player.x, 600);
page.tap('Pause');

// the wall cleared: another, the bat as it was; that one too, and it is won
const clear = () => {
  for (const brick of wall) brick.visible = brick === wall[5];
  serve(wall[5].x + 10, wall[5].y + 20, 0, -240);
  frames(3);
};
clear();
assert.strictEqual(status.walls, 1);
assert.strictEqual(left(), 112);
assert.strictEqual(state(), 'playing');
assert.strictEqual(player.look, 'half');
clear();
assert.strictEqual(state(), 'over');
assert.strictEqual(message.look, 'won');
page.draw();

// again from the start, and lost with the last ball
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.deepStrictEqual([status.score, status.balls, status.walls], [0, 3, 0]);
assert.strictEqual(left(), 112);
assert.strictEqual(player.width, 64);
page.tap('Digit1');
status.balls = 1;
serve(300, 705, 0, 240);
frames(4);
assert.strictEqual(state(), 'over');
assert.strictEqual(message.look, 'lost');

// left alone at the title it plays by itself until a key, whatever the mouse does
page.tap('Space');
frames(60 * 12);
assert.strictEqual(page.at('demoPlaying'), true);
assert.strictEqual(state(), 'playing');
const before = player.x;
page.point(400, 300);
near(assert, player.x, before);
page.tap('KeyA');
assert.strictEqual(state(), 'title');

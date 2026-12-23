// cueball.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What cueball written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [cueball, rack, balls, cue, player, pockets, message] = ['cueball', 'rack', 'balls', 'cue', 'player', 'pockets', 'message'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const roll = (ball, x, y, across, down) => Object.assign(ball, { x, y, velocityX: across, velocityY: down });
const start = () => {
  page.tap('Digit1');
  frames(1);
};

assert.strictEqual(balls.length, 7);
assert.deepStrictEqual([cueball.width, cueball.mass, cueball.drag, cue.mass], [24, 1, 0.96, undefined]);
start();
page.draw();

// the tip sends the white ball off at twice its own speed and goes on itself
page.key('KeyD', true);
frames(9);
page.key('KeyD', false);
near(assert, cueball.velocityX, 480, 5);
assert.ok(page.takeSounds().includes('click'));

// the cloth takes half its speed in 0.96 seconds, however long the frames are
rack.forEach((ball, index) => roll(ball, 100 + 60 * index, 60, 0, 0));
roll(cue, 30, 560, 0, 0);
roll(cueball, 100, 400, 200, 0);
for (let i = 0; i < 32; ++i) page.frame(0.03);
near(assert, cueball.velocityX, 100);
near(assert, cueball.x, 100 + 100 * 0.96 / Math.log(2), 0.1);

// straight on, it stops dead and the other goes on in its place
roll(cueball, 300, 300, 300, 0);
roll(rack[0], 330, 300, 0, 0);
frames(3);
near(assert, cueball.velocityX, 0);
near(assert, rack[0].velocityX, 300, 12);

// a thin cut sends both off, square to each other
roll(cueball, 300, 300, 300, 0);
roll(rack[0], 330, 317, 0, 0);
frames(6);
assert.ok(cueball.velocityY < 0 && rack[0].velocityY > 0);
near(assert, cueball.velocityX * rack[0].velocityX + cueball.velocityY * rack[0].velocityY, 0, 1e-3);

// off a cushion
roll(rack[0], 330, 100, 0, 0);
roll(cueball, 200, 30, 60, -300);
frames(4);
assert.ok(cueball.velocityY > 280);
near(assert, cueball.velocityX / cueball.velocityY, 0.2);

// the white ball in a pocket costs a point and is back on its spot
roll(cueball, pockets[4].x + 10, 500, 0, 600);
frames(6);
assert.strictEqual(player.score, -1);
assert.deepStrictEqual([cueball.x, cueball.y, cueball.velocityY, cueball.visible], [200, 288, 0, true]);

// the others stay in it, and the last of them ends the game
for (const ball of rack) {
  assert.strictEqual(state(), 'playing');
  roll(ball, pockets[4].x + 10, 500, 0, 600);
  frames(6);
  assert.strictEqual(ball.visible, false);
}
assert.strictEqual(player.score, 5);
assert.deepStrictEqual([state(), message.look], ['over', 'won']);
page.draw();

// again: all back in the rack, at rest
page.tap('Space');
start();
assert.deepStrictEqual([player.score, rack.filter(ball => ball.visible).length], [0, 6]);
assert.deepStrictEqual([rack[3].x, rack[3].y, rack[3].velocityX], [542, 264, 0]);

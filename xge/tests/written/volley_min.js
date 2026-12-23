// volley_min.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What volley_min.xml written out as a page must do. The page shares no code
// with the engine, so this checks what happens, not every frame.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const file = process.argv[2];
const sixtieth = 1 / 60;
const served = ball => ball.x === 632 && ball.y === 352
  && Math.abs(Math.hypot(ball.velocityX, ball.velocityY) - 360) < 1e-6
  && Math.abs(ball.velocityY) <= 180 + 1e-6;

function game() {
  const page = open(file);
  return { page, ball: page.at('ball'), paddle1: page.at('paddle1'), paddle2: page.at('paddle2') };
}

const checks = {
  'served from the middle, to either side, within 30 degrees of level'() {
    const ways = new Set();
    for (let i = 0; i < 40; ++i) {
      const { ball } = game();
      assert.ok(served(ball));
      ways.add(Math.sign(ball.velocityX));
    }
    assert.strictEqual(ways.size, 2);
  },

  'bounces off the top and the bottom, at the wall and not past it'() {
    const { page, ball } = game();
    Object.assign(ball, { x: 600, y: 3, velocityX: 180, velocityY: -300 });
    page.frame(sixtieth);
    assert.strictEqual(ball.velocityY, 300);
    near(assert, ball.y, 2); // 3 up, then the 2 left of the frame's 5 back down
    ball.y = 720 - 16 - 3;
    page.frame(sixtieth);
    assert.strictEqual(ball.velocityY, -300);
    near(assert, ball.y, 720 - 16 - 2);
  },

  'past either side it is served again'() {
    for (const way of [-1, 1]) {
      const { page, ball } = game();
      Object.assign(ball, { x: way < 0 ? -1 : 1265, y: 100, velocityX: way * 360, velocityY: 0 });
      page.frame(0);
      assert.ok(served(ball));
    }
  },

  'the paddles go 300 a second while a key is held, and stop at the window'() {
    const { page, ball, paddle1, paddle2 } = game();
    ball.velocityX = ball.velocityY = 0;
    assert.ok(page.key('KeyW', true));
    page.frame(sixtieth);
    near(assert, paddle1.y, 295);
    page.key('KeyS', true); // both ways: still
    page.frame(sixtieth);
    near(assert, paddle1.y, 295);
    page.key('KeyS', false);
    for (let i = 0; i < 100; ++i) page.frame(sixtieth);
    assert.strictEqual(paddle1.y, 0);
    page.key('KeyW', false);
    page.key('ArrowDown', true);
    for (let i = 0; i < 100; ++i) page.frame(sixtieth);
    assert.strictEqual(paddle2.y, 600);
    page.blur();
    page.key('ArrowUp', true);
    page.frame(sixtieth);
    near(assert, paddle2.y, 595);
  },

  'a paddle sends it back at the same speed, by where it was met'() {
    for (const [along, way] of [[-0.5, -1], [0, 0], [0.5, 1]]) {
      const { page, ball, paddle1 } = game();
      Object.assign(ball, { x: 52, y: paddle1.y + 52 + along * 60, velocityX: -360, velocityY: 0 });
      page.frame(sixtieth);
      assert.ok(ball.velocityX > 0);
      assert.strictEqual(Math.sign(Math.round(ball.velocityY)), way);
      near(assert, ball.velocityY, 360 * Math.sin(along * Math.PI / 4));
      near(assert, Math.hypot(ball.velocityX, ball.velocityY), 360);
    }
  },

  'a fast ball in a long frame does not pass through a paddle'() {
    for (const speed of [360, 3000, 20000]) {
      const { page, ball, paddle1, paddle2 } = game();
      Object.assign(ball, { x: 200, y: paddle1.y + 52, velocityX: -speed, velocityY: 0 });
      page.frame(170 / speed); // 150 to the paddle's face, 20 back
      near(assert, ball.x, 70);
      assert.strictEqual(ball.velocityX, speed);
      assert.strictEqual(paddle2.x, 1230);
    }
  },

  'a second goes as far in 8 frames as in 60'() {
    const ends = [8, 60].map(frames => {
      const { page, ball, paddle1 } = game();
      Object.assign(ball, { x: 100, y: 20, velocityX: 200, velocityY: -300 });
      page.key('KeyS', true);
      for (let i = 0; i < frames; ++i) page.frame(1 / frames);
      return [ball.x, ball.y, paddle1.y];
    });
    ends[0].forEach((end, i) => near(assert, end, ends[1][i], 1e-6));
  },

  'F11 fills the screen and goes back, once a press'() {
    const { page } = game();
    page.key('F11', true);
    page.key('F11', true); // the keyboard repeating
    assert.ok(page.isFullscreen());
    page.key('F11', false);
    page.key('F11', true);
    assert.ok(!page.isFullscreen());
    assert.ok(!page.key('F5', true)); // the browser's own keys are left to it
  },

  'played for a minute it is returned, served again and never lost'() {
    const { page, ball } = game();
    const keys = ['KeyW', 'ArrowDown', 'KeyS', 'ArrowUp'];
    let returns = 0;
    let serves = 0;
    for (let i = 0; i < 3600; ++i) {
      const key = keys[Math.floor(i / 30) % 4];
      if (i % 30 === 0) page.key(key, true);
      if (i % 30 === 20) page.key(key, false);
      const before = { ...ball };
      page.frame(sixtieth);
      if (Math.abs(ball.x - before.x) > 100) ++serves;
      else if (before.velocityX * ball.velocityX < 0) ++returns;
      assert.ok(ball.x >= -0.001 && ball.x <= 1264.001 && ball.y >= -0.001 && ball.y <= 704.001);
      near(assert, Math.hypot(ball.velocityX, ball.velocityY), 360);
    }
    assert.ok(serves > 0);
    assert.ok(returns > 0);
  },
};

for (const [what, check] of Object.entries(checks)) {
  check();
  console.log(`ok: ${what}`);
}

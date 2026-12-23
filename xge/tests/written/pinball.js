// pinball.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What pinball written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const start = () => {
  const page = open(process.argv[2]);
  page.draw();
  page.tap('Digit1');
  frames(page, 3);
  return page;
};
const frames = (page, count) => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };

// the ball's middle put there, going that way
const put = (page, x, y, velocityX = 0, velocityY = 0) =>
  Object.assign(page.at('ball'), { x: x - 6, y: y - 6, velocityX, velocityY });
const middle = page => page.at('({ x: ball.x + 6, y: ball.y + 6 })');

// the plunger is pulled back while space is held, and shoots the ball up the lane
{
  const page = start();
  near(assert, middle(page).x, 445, 0.5);
  near(assert, middle(page).y, 594, 0.5);
  page.key('Space', true);
  frames(page, 80);
  near(assert, page.at('plunger.power'), 100, 0.5);
  near(assert, middle(page).y, 614, 1);
  page.key('Space', false);
  near(assert, page.at('ball.velocityY'), -1080, 0.5);
  for (let i = 0; i < 80 && middle(page).x > 430; ++i) frames(page, 1);
  assert.ok(middle(page).x < 430 && middle(page).y < 130);
}

// a flipper turns about its hinge in one eased stroke, and sends the ball back up
{
  const page = start();
  put(page, 185, 520, 0, 180);
  page.key('KeyA', true);
  for (const heading of [25.98, 15, 0, -15, -25.98, -30]) {
    frames(page, 1);
    near(assert, page.at('leftflipper.heading'), heading, 0.05);
    const hinge = page.at('hingeOf(leftflipper)');
    near(assert, hinge.x, 141, 0.01);
    near(assert, hinge.y, 539, 0.01);
  }
  assert.ok(page.at('ball.velocityY') < -360);
  page.draw();
  page.key('KeyA', false);
  frames(page, 20);
  near(assert, page.at('leftflipper.heading'), 30, 0.5);
  assert.ok(middle(page).y < 400);
}

// a ball on a flipper at rest rolls off it and down the drain
{
  const page = start();
  put(page, 170, 540);
  frames(page, 200);
  assert.strictEqual(page.at('table.balls'), 2);
  near(assert, middle(page).x, 445, 0.5);
}

// on a raised flipper it comes to lie still, and rolls on once that drops
{
  const page = start();
  page.key('KeyA', true);
  frames(page, 6);
  put(page, 185, 500);
  frames(page, 120);
  const settled = middle(page);
  assert.ok(settled.x < 155);
  frames(page, 60);
  assert.deepStrictEqual({ ...middle(page) }, { ...settled });
  page.key('KeyA', false);
  frames(page, 30);
  assert.ok(middle(page).x > settled.x + 20);
  page.key('KeyA', true);
  frames(page, 8);
  assert.ok(page.at('ball.velocityY') < -480);
}

// a bumper scores, lights and kicks the ball off faster; three lanes give a bonus
{
  const page = start();
  put(page, 225, 220, 0, 240);
  for (let i = 0; i < 10 && page.at('ball.velocityY') > 0; ++i) frames(page, 1);
  assert.strictEqual(page.at('table.score'), 100);
  assert.strictEqual(page.at('bumper3.look'), 'lit');
  assert.ok(page.at('ball.velocityY') < -240);
  for (const x of [185, 225, 265]) {
    put(page, x, 62, 0, 120);
    frames(page, 8);
  }
  assert.strictEqual(page.at('table.score'), 1250);
  assert.strictEqual(page.at('table.lit'), 0);
}

// a bumper has a color in each of its looks
assert.deepStrictEqual(page.at('[bumper1.looks.dark.color, bumper1.looks.lit.color]').join(' '), 'red white');

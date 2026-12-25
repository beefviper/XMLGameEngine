// baseline.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What baseline written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const start = () => {
  const page = open(process.argv[2]);
  page.draw();
  page.tap('Digit2');
  return page;
};
const frames = (page, count) => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };

// the ball flies over the court, its shadow under it, and springs up where it lands
{
  const page = start();
  const [ball, shadow] = ['ball', 'shadow'].map(page.at);
  near(assert, ball.altitude, 60);
  frames(page, 20);
  assert.ok(ball.altitude > 60);
  assert.deepStrictEqual([shadow.x, shadow.y], [ball.x, ball.y]);
  page.draw();

  let before = ball.rise;
  for (let i = 0; i < 60 && ball.rise <= before; ++i) {
    before = ball.rise;
    frames(page, 1);
  }
  near(assert, ball.rise, -0.7 * (before - 15), 0.01);
}

// each computer misjudges the ball, by another number each game
{
  const page = start();
  const [cpu, player] = ['cpu', 'player'].map(page.at);
  assert.ok(cpu.misjudged !== 0 && Math.abs(cpu.misjudged) <= 30, `${cpu.misjudged}`);
  assert.notStrictEqual(cpu.misjudged, player.misjudged);
}

// it is drawn as high above its place as it is up
{
  const page = start();
  page.at('states.playing.things = [ball]');
  Object.assign(page.at('ball'), { x: 300, y: 200, altitude: 50 });
  const drawn = page.at('(() => { const { arc } = pen; let at; pen.arc = (x, y) => { at = [x, y]; }; draw(); pen.arc = arc; return at; })()');
  assert.deepStrictEqual([...drawn], [306, 156]);
}

// a ball is hit back only when it is low enough to reach
{
  const page = start();
  const ball = page.at('ball');
  Object.assign(ball, { x: 400, y: 480, velocityX: 0, velocityY: 180, altitude: 200, rise: 0 });
  frames(page, 20);
  assert.ok(ball.velocityY > 0);
  Object.assign(ball, { x: 400, y: 500, altitude: 20 });
  frames(page, 6);
  near(assert, ball.velocityY, -270, 0.01);
  assert.ok(ball.rise > 0);
}

// a fourth point against thirty or less takes the game, and from deuce it goes on
{
  const page = start();
  const [ball, player, cpu, playerscore] = ['ball', 'player', 'cpu', 'playerscore'].map(page.at);
  player.points = 3;
  cpu.points = 2;
  Object.assign(ball, { x: 20, y: 2, velocityX: 0, velocityY: -180 });
  frames(page, 2);
  assert.deepStrictEqual([player.games, player.points, cpu.points], [1, 0, 0]);

  player.points = 4;
  cpu.points = 3;
  Object.assign(ball, { x: 20, y: 594, velocityX: 0, velocityY: 180 });
  frames(page, 2);
  assert.deepStrictEqual([player.games, player.points, cpu.points], [1, 3, 3]);
  assert.strictEqual(playerscore.words(), 'P1 1 40');
}

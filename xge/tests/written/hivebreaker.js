// hivebreaker.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What hivebreaker written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const start = () => {
  const page = open(process.argv[2]);
  page.draw();
  page.tap('Digit1');
  page.frame(1 / 60);
  return page;
};
const frames = (page, count) => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const state = page => page.at('Object.keys(states).find(name => states[name] === current())');

// the even bands of the haze show their pictures the other way round
{
  const page = start();
  assert.ok(page.at('theZone[0].animation.frames[0] === pictures.zoneA && theZone[1].animation.frames[0] === pictures.zoneB'));
  assert.ok(page.at('theZone[8].animation.frames[0] === pictures.zoneA'));
}

// the guard turns towards the wasp, and does nothing in the haze
{
  const page = start();
  const [wasp, guard, player, wreck] = ['wasp', 'guard', 'player', 'wreck'].map(page.at);
  Object.assign(wasp, { x: 100, y: 500 });
  Object.assign(guard, { x: 100, y: 100, velocityX: 0, velocityY: -96 });
  frames(page, 30);
  near(assert, Math.hypot(guard.velocityX, guard.velocityY), 96, 0.1);
  near(assert, guard.velocityY, -48, 1);

  Object.assign(wasp, { x: 310, y: 300 });
  Object.assign(guard, { x: 315, y: 305 });
  frames(page, 5);
  assert.strictEqual(state(page), 'playing');
  Object.assign(wasp, { x: 100, y: 300 });
  Object.assign(guard, { x: 110, y: 305 });
  frames(page, 1);
  assert.strictEqual(state(page), 'hit');

  // it bursts where it was, a fury there is gone, and it is back with one life less
  near(assert, wreck.x, 100, 0.01);
  page.at('makeFury()');
  page.draw();
  frames(page, 90);
  assert.deepStrictEqual([state(page), player.lives, wasp.visible, page.at('furys.length')], ['playing', 3, true, 0]);
}

// the dart goes the way the wasp last flew, across the corner with two keys down
{
  const page = start();
  const shot = () => {
    page.at('despawnAll(darts)');
    page.tap('Space');
    frames(page, 1);
    const [{ velocityX, velocityY }] = page.at('darts');
    return [Math.round(velocityX), Math.round(velocityY)];
  };
  assert.deepStrictEqual(shot(), [420, 0]);
  page.key('KeyW', true);
  assert.deepStrictEqual(shot(), [0, -420]);
  page.key('KeyA', true);
  assert.deepStrictEqual(shot(), [-297, -297]);
  page.key('KeyW', false);
  page.key('KeyA', false);
  assert.deepStrictEqual(shot(), [-420, 0]);
}

// a bite brings the stinger, whose blast takes the queen
{
  const page = start();
  const [wasp, cells, queen, stinger, player, blasts] = ['wasp', 'cells', 'queen', 'stinger', 'player', 'blasts'].map(page.at);
  page.tap('Space');
  frames(page, 1);
  assert.strictEqual(blasts.length, 0);
  Object.assign(wasp, { x: cells[20].x - 30, y: cells[20].y - 5 });
  page.key('KeyD', true);
  frames(page, 10);
  page.key('KeyD', false);
  assert.ok(player.score >= 69);
  assert.ok(stinger.visible);
  near(assert, stinger.y, wasp.y + 4, 0.01);
  page.tap('Space');
  frames(page, 1);
  assert.deepStrictEqual([blasts.length, stinger.visible], [1, false]);

  const { score } = player;
  Object.assign(blasts[0], { x: queen.x + 4, y: queen.y + 4 });
  frames(page, 2);
  assert.deepStrictEqual([player.score, state(page)], [score + 1000, 'destroyed']);
  page.draw();
  frames(page, 125);
  assert.strictEqual(state(page), 'playing');
  assert.ok(queen.visible && cells.every(cell => cell.visible));
}

// dockside.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What dockside written out as a page must do.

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
const state = page => page.at('Object.keys(states).find(name => states[name] === current())');
const at = page => ({
  hook: page.at('hook1'), shark: page.at('theShark'), left: page.at('left'), herring: page.at('herring1'), bream: page.at('bream1'),
});

// a fish that takes the hook hangs where it bit, and is reeled up and landed for its weight
{
  const page = start();
  const { hook, shark, left, herring } = at(page);
  shark.x = 600;
  Object.assign(herring, { x: 195, y: 330, velocityX: 0 });
  for (const [name, y] of [['herring2', 330], ['bream2', 430], ['grouper1', 480]]) Object.assign(page.at(name), { x: 500, y });
  page.key('KeyS', true);
  frames(page, 60);
  assert.strictEqual(hook.carried, herring);
  assert.strictEqual(hook.line, 2);
  page.key('KeyS', false);

  page.key('KeyW', true);
  const hangs = [herring.x - hook.x, herring.y - hook.y];
  frames(page, 10);
  near(assert, herring.x - hook.x, hangs[0], 0.01);
  near(assert, herring.y - hook.y, hangs[1], 0.01);
  shark.x = 600;
  frames(page, 80);
  assert.deepStrictEqual([left.score, hook.line, hook.carried], [2, 0, undefined]);
  near(assert, Math.abs(shark.velocityX), 132, 0.01);
}

// the shark eats a fish on a line
{
  const page = start();
  const { hook, shark, left, bream } = at(page);
  Object.assign(bream, { x: 215, y: 212, velocityX: -120 });
  frames(page, 10);
  assert.strictEqual(hook.carried, bream);
  Object.assign(shark, { x: 100, y: 205, velocityX: 120 });
  frames(page, 30);
  assert.deepStrictEqual([hook.carried, hook.line, left.score], [undefined, 0, 0]);
}

// a hook put back while its key is down goes on once any key is let go
{
  const page = start();
  const { hook } = at(page);
  page.key('KeyD', true);
  page.key('ArrowUp', true);
  frames(page, 5);
  hook.velocityX = 0;
  frames(page, 2);
  assert.strictEqual(hook.velocityX, 0);
  page.key('ArrowUp', false);
  assert.ok(hook.velocityX > 0);
}

// the first to 75 pounds wins, and the words say who
{
  const page = start();
  page.at('right').score = 75;
  frames(page, 2);
  assert.strictEqual(state(page), 'over');
  assert.match(JSON.stringify(page.at('winner')), /2/);
  page.draw();
  page.tap('Space');
  assert.strictEqual(state(page), 'title');
  assert.strictEqual(page.at('right.score'), 0);
}

// a computer at each dock lands fish
{
  const page = open(process.argv[2]);
  page.tap('Digit0');
  frames(page, 60 * 60);
  assert.ok(page.at('left.score + right.score') > 0);
}

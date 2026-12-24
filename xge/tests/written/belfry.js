// belfry.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Belfry written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, pool, tune, heard, cue] = ['status', 'pool', 'tune', 'heard', 'cue'].map(page.at);
const topOf = page.at('topOf');
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const until = turn => { for (let i = 0; i < 1200 && status.turn !== turn; ++i) page.frame(1 / 60); };
const bells = ['KeyW', 'KeyA', 'KeyD', 'KeyS'];

// every stroke lies in the pool, in any order
assert.strictEqual(pool.has.length, 128);
assert.deepStrictEqual([1, 2, 3, 4].map(bell => pool.has.filter(stroke => stroke.bell === bell).length), [32, 32, 32, 32]);
assert.ok(pool.has.some((stroke, i) => stroke.bell !== pool.has[0].bell && i < 32));

page.draw();
page.tap('Digit1');
assert.strictEqual(state(), 'playing');

// the tune is one stroke longer each round, and is rung back in the order it was heard
let rung = [];
for (let round = 1; round <= 4; ++round) {
  const next = topOf(pool).bell;
  until(1);
  rung.push(next);
  assert.strictEqual(cue.look, 'ring');
  assert.strictEqual(pool.has.length, 128 - round);
  assert.deepStrictEqual([...tune.has].reverse().map(stroke => stroke.bell), rung);
  for (const bell of rung) page.tap(bells[bell - 1]);
  page.frame(1 / 60);
  assert.strictEqual(status.score, round);
  assert.strictEqual(cue.look, 'listen');
}

// while it is heard no key rings
page.tap(bells[0]);
page.tap(bells[1]);
assert.strictEqual(status.turn, 3);

// a wrong bell ends the peal, and a new game begins with every stroke back
until(1);
page.tap(bells[topOf(tune).bell % 4]);
page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.tap('Space');
assert.deepStrictEqual([status.score, status.turn], [0, 3]);
assert.deepStrictEqual([pool, tune, heard].map(holder => holder.has.length), [128, 0, 0]);

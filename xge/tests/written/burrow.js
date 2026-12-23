// burrow.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Burrow written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const [status, mole, soil, stones, bugs, beetles, puffs, ground] =
  ['status', 'mole', 'soil', 'stones', 'bugs', 'beetles', 'puffs', 'ground'].map(page.at);
const isPlayed = state => page.at(`current() === states.${state}`);
const put = (thing, column, row) => Object.assign(thing, {
  x: ground.x + (column + 0.5) * 32 - thing.width / 2, y: ground.y + (row + 0.5) * 32 - thing.height / 2,
  velocityX: 0, velocityY: 0, walk: undefined,
});
const soilAt = (column, row) => soil.find(({ x, y }) => x === ground.x + column * 32 && y === ground.y + row * 32);
const tileOf = thing => [...page.at('tileUnder')(ground, thing)];
page.draw();
page.tap('Digit1');
page.draw();
bugs.forEach(bug => { bug.timers = bug.timers.filter(timer => timer.look === 'dazed'); });
stones.forEach(stone => { stone.visible = false; });
bugs.forEach(bug => Object.assign(bug, { x: -100, velocityX: 0, velocityY: 0, walk: undefined }));

// it digs as it goes, turned that way, only while a key is down
const [column, row] = tileOf(mole);
page.key('KeyS', true);
pass(1.5);
assert.strictEqual(mole.heading, 180);
page.key('KeyS', false);
pass(0.1);
assert.ok(tileOf(mole)[1] > row + 1);
assert.strictEqual(soilAt(column, row + 1)?.visible ?? false, false);
const { y } = mole;
pass(0.5);
assert.strictEqual(mole.y, y);

// one puff at a time, from its nose; soil stops it
page.tap('Space');
page.tap('Space');
assert.strictEqual(puffs.length, 1);
pass(0.5);
assert.strictEqual(puffs.length, 0);

// three of them before it comes round puff a bug away
const [bug] = beetles;
const [atColumn, atRow] = tileOf(mole);
for (let i = 1; i < 4; ++i) soilAt(atColumn + i, atRow).visible = false;
put(mole, atColumn, atRow);
page.key('KeyD', true);
pass(0.05);
page.key('KeyD', false);
put(bug, atColumn + 2, atRow);
const { score } = status;
page.tap('Space');
pass(0.4);
assert.deepStrictEqual([bug.look, bug.hits], ['dazed', 1]);
pass(2);
assert.deepStrictEqual([bug.look, bug.hits], ['awake', 0]);
for (let i = 0; i < 3; ++i) {
  page.tap('Space');
  pass(0.4);
}
assert.deepStrictEqual([bug.visible, status.score], [false, score + 200]);
page.draw();

// a stone dug out from under rocks, drops, crushes what is below and breaks
const [stone] = stones;
const other = bugs[1];
stone.visible = true;
for (let down = 5; down < 9; ++down) {
  const lump = soilAt(3, down);
  if (lump) lump.visible = false;
}
put(stone, 3, 5);
put(mole, 3, 6);
put(other, 3, 7);
page.key('KeyD', true);
pass(0.5);
assert.strictEqual(stone.look, 'rocking');
page.key('KeyD', false);
const was = status.score;
pass(3);
assert.deepStrictEqual([stone.visible, other.visible, status.score], [false, false, was + 1000]);

// awake it keeps to the tunnels, its eyes go through soil until they are out of it
const digger = bugs[2];
digger.look = 'awake';
const inSoil = page.at('shutTiles')(digger).size;
digger.look = 'eyes';
assert.ok(page.at('shutTiles')(digger).size < inSoil);

// caught by a bug: a life, and the soil stays dug
const dug = soil.filter(lump => !lump.visible).length;
digger.look = 'awake';
Object.assign(digger, { x: mole.x + 25, y: mole.y, velocityX: -30 });
pass(0.2);
assert.ok(isPlayed('caught'));
page.draw();
pass(3);
assert.deepStrictEqual([isPlayed('playing'), status.lives], [true, 2]);
assert.ok(soil.filter(lump => !lump.visible).length >= dug);

// every bug gone: the next garden, whole again
bugs.forEach(one => { one.visible = false; });
pass(0.1);
assert.ok(isPlayed('cleared'));
pass(4);
assert.deepStrictEqual([isPlayed('playing'), status.garden, soil.every(lump => lump.visible), bugs.every(one => one.visible)], [true, 2, true, true]);

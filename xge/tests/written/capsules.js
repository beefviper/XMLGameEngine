// capsules.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What capsules.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, bottle, next, capsules] = ['status', 'bottle', 'next', 'capsules'].map(page.at);
const [redHalves, yellowHalves, blueHalves] = ['redHalves', 'yellowHalves', 'blueHalves'].map(page.at);
const [redgerm, yellowgerm, bluegerm] = ['redgerm', 'yellowgerm', 'bluegerm'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const falling = () => capsules.find(capsule => capsule.map === bottle);
const cells = things => [...things].map(thing => [thing.column, thing.row]);
const germs = () => [...redgerm, ...yellowgerm, ...bluegerm];
const lay = (make, column, row) => {
  const thing = page.at(make)();
  page.at('putInCell')(thing, bottle, column, row);
  return thing;
};
// Two halves of one capsule lying in the bottle.
const layPair = (makes, places) => {
  const mates = makes.map((make, i) => lay(make, ...places[i]));
  for (const mate of mates) mate.mates = mates;
  return mates;
};

page.draw();
page.tap('Digit1');
frames(12);
assert.deepStrictEqual([status.germs, status.place, germs().length, capsules.length], [8, 0, 8, 2]);
assert.ok(germs().every(germ => germ.row > 6));
page.draw();

// its halves are open towards each other, however it is turned
assert.deepStrictEqual(cells(falling().blocks), [[4, 1], [5, 1]]);
assert.deepStrictEqual([...falling().blocks].map(half => half.look), ['openright', 'openleft']);
page.tap('KeyW');
frames(1);
assert.deepStrictEqual([...falling().blocks].map(half => half.column), [4, 4]);
assert.deepStrictEqual([...falling().blocks].map(half => half.look).sort(), ['opendown', 'openup']);
page.tap('KeyE');
assert.deepStrictEqual([...falling().blocks].map(half => half.row), [falling().blocks[0].row, falling().blocks[0].row]);

// down, and the one waiting comes in
const waiting = capsules.find(capsule => capsule.map === next);
const gone = falling();
page.key('KeyS', true);
for (let i = 0; i < 200 && falling() === gone; ++i) frames(1);
page.key('KeyS', false);
assert.deepStrictEqual([falling(), capsules.length], [waiting, 2]);

// four alike: the germ goes with them, a half is left alone, and falls; germs stay
for (const list of [redHalves, yellowHalves, blueHalves, redgerm, yellowgerm, bluegerm]) {
  for (const thing of [...list]) if (!thing.shape || !capsules.includes(thing.shape)) list.splice(list.indexOf(thing), 1);
}
status.germs = 2;
lay('makeRedgerm', 1, 12);
lay('makeBluegerm', 8, 10);
for (const column of [2, 3]) lay('makeRed', column, 12).mates = [];
const [red, blue] = layPair(['makeRed', 'makeBlue'], [[4, 12], [4, 11]]);
const [one, other] = layPair(['makeYellow', 'makeBlue'], [[5, 10], [6, 10]]);
assert.strictEqual(red.mates.length, 2);
page.takeSounds();
page.at('checkBottle')();
assert.deepStrictEqual([redgerm.length, bluegerm.length], [0, 1]);
assert.deepStrictEqual(cells([blue, one, other, bluegerm[0]]), [[4, 16], [5, 16], [6, 16], [8, 10]]);
frames(1);
assert.deepStrictEqual([blue.look, one.look, other.look], ['alone', 'openright', 'openleft']);
assert.deepStrictEqual([status.score, status.germs], [100, 1]);
assert.deepStrictEqual([...page.takeSounds()], ['match', 'germ']);

// the last germ gone: an empty bottle, more germs, and faster
bluegerm.length = 0;
frames(2);
assert.deepStrictEqual([status.level, status.score, capsules.length], [2, 200, 2]);
assert.ok(Math.abs(status.gravity - 0.72) < 1e-9);
frames(15);
assert.strictEqual(germs().length, 12);

// the neck blocked
for (const list of [redgerm, yellowgerm, bluegerm]) list.length = 0;
status.germs = 1;
for (let row = 3; row <= 16; ++row) lay(row % 2 ? 'makeRedgerm' : 'makeBluegerm', 4, row);
lay('makeYellowgerm', 5, 2);
frames(200);
assert.ok(page.at('current() === states.over'));
page.draw();
page.tap('Space');
frames(1);
assert.ok(page.at('current() === states.title'));
assert.deepStrictEqual([germs().length, capsules.length, status.level], [0, 0, 1]);

// beaddrop.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What beaddrop.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, board, next, pieces, beads] = ['status', 'board', 'next', 'pieces', 'beads'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const falling = () => pieces.find(piece => piece.map === board);
const place = thing => [thing.column, thing.row];
const looks = () => [...falling().blocks].map(bead => bead.look);
const paint = colors => falling().blocks.forEach((bead, i) => { bead.look = colors[i]; });
const land = () => {
  const piece = falling();
  page.key('KeyS', true);
  for (let i = 0; i < 100 && falling() === piece; ++i) page.frame(1 / 60);
  page.key('KeyS', false);
};
// A bead lying in the well.
const lay = (color, column, row) => {
  const bead = page.at('makeBead')();
  bead.look = color;
  page.at('putInCell')(bead, board, column, row);
};

page.draw();
page.tap('Digit1');
frames(2);
assert.deepStrictEqual([pieces.length, beads.length], [2, 6]);
assert.deepStrictEqual([place(falling()), [...falling().blocks].map(bead => bead.row)], [[4, 1], [1, 2, 3]]);

// aside, and no further than the wall
page.tap('KeyA');
assert.deepStrictEqual(place(falling()), [3, 1]);
for (let i = 0; i < 9; ++i) page.tap('KeyA');
assert.deepStrictEqual(place(falling()), [1, 1]);

// its colors go round, and back
paint(['white', 'cyan', 'gold']);
page.tap('KeyW');
assert.deepStrictEqual(looks(), ['gold', 'white', 'cyan']);
page.tap('KeyQ');
assert.deepStrictEqual(looks(), ['white', 'cyan', 'gold']);

// it falls by itself, lands, and the one waiting comes in
frames(70);
assert.ok(falling().row > 1);
const waiting = pieces.find(piece => piece.map === next);
page.takeSounds();
land();
assert.strictEqual(falling(), waiting);
assert.deepStrictEqual([pieces.length, beads.length, status.score], [2, 9, 0]);
assert.deepStrictEqual([...beads.slice(0, 3)].map(place), [[1, 10], [1, 11], [1, 12]]);
assert.ok([...page.takeSounds()].includes('land'));

// three alike in a line go, and what falls makes another
beads.splice(0, beads.length, ...beads.filter(bead => pieces.includes(bead.shape)));
lay('white', 1, 12);
lay('white', 2, 12);
page.tap('KeyA');
paint(['gold', 'gold', 'gold']);
page.key('KeyS', true);
while (falling().row < 4) frames(1);
page.key('KeyS', false);
lay('white', 3, 1);
lay('cyan', 7, 12);
land();
assert.deepStrictEqual([status.lines, status.score], [2, 25 + 50]);
const left = beads.filter(bead => bead.map === board && bead.shape !== falling());
assert.deepStrictEqual([...left].map(bead => [bead.look, ...place(bead)]), [['cyan', 7, 12]]);

// eight lines: the next level, and faster
const slow = status.gravity;
status.lines = 8;
frames(1);
assert.deepStrictEqual([status.level, status.next], [2, 16]);
assert.ok(Math.abs(status.gravity - slow * 0.8) < 1e-9);

// no room for another is the end
for (let row = 2; row <= 12; ++row) lay(row % 2 ? 'white' : 'peach', 4, row);
for (let i = 0; i < 9; ++i) page.tap('KeyD');
land();
frames(2);
assert.ok(page.at('current() === states.over'));
page.draw();
page.tap('Space');
frames(1);
assert.ok(page.at('current() === states.title'));
assert.deepStrictEqual([beads.length, pieces.length, status.level], [0, 0, 1]);

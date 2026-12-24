// quadfall.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What quadfall.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, board, theHold, next, pieces, pebbles, ghost] = ['status', 'board', 'theHold', 'next', 'pieces', 'pebbles', 'ghost'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const on = map => pieces.find(piece => piece.map === map);
const cells = piece => [...piece.blocks].map(block => [block.column, block.row]);
const lying = () => [...pebbles].filter(pebble => pebble.map === board && !pebble.shape);
// This shape in place of the one falling.
const put = name => {
  const old = on(board);
  if (old) {
    for (const block of old.blocks) pebbles.splice(pebbles.indexOf(block), 1);
    pieces.splice(pieces.indexOf(old), 1);
  }
  assert.ok(page.at('spawnShape')(page.at('shapes')[name], board, 5, 1));
};
const lay = (column, row) => page.at('putInCell')(board.letters.b(), board, column, row);

page.draw();
page.tap('Digit1');
frames(2);
assert.strictEqual(pieces.length, 2);
assert.strictEqual(ghost.filter(mark => mark.map).length, 4);

// it turns in its square, and off a wall
put('bar');
assert.deepStrictEqual(cells(on(board)), [[5, 2], [6, 2], [7, 2], [8, 2]]);
page.tap('KeyW');
assert.deepStrictEqual(cells(on(board)), [[7, 1], [7, 2], [7, 3], [7, 4]]);
for (let i = 0; i < 12; ++i) page.tap('KeyD');
assert.strictEqual(on(board).blocks[0].column, 12);
page.tap('KeyW');
assert.deepStrictEqual(cells(on(board)).map(([column]) => column).sort((a, b) => a - b), [9, 10, 11, 12]);
put('tee');
page.tap('KeyQ');
page.tap('KeyW');
assert.deepStrictEqual(cells(on(board)), [[6, 1], [5, 2], [6, 2], [7, 2]]);

// held aside, once a shape
const [first, second] = [on(board), on(next)];
page.tap('KeyC');
assert.deepStrictEqual([on(theHold), on(board), status.holding, status.swapped], [first, second, 1, 1]);
page.tap('KeyC');
assert.strictEqual(on(board), second);

// dropped, it lies where its shadow was
frames(1);
const shadow = [...ghost].map(mark => [mark.column, mark.row]);
page.takeSounds();
page.tap('Space');
frames(1);
assert.deepStrictEqual(lying().map(block => [block.column, block.row]).sort(), [...shadow].sort());
assert.ok([...page.takeSounds()].includes('land'));
assert.strictEqual(status.swapped, 0);
page.tap('KeyC');
assert.strictEqual(on(board), first);

// two rows full at once, and what lay on them comes down
for (const pebble of lying()) pebbles.splice(pebbles.indexOf(pebble), 1);
for (let column = 1; column <= 10; ++column) for (const row of [17, 18]) lay(column, row);
lay(1, 16);
put('block');
for (let i = 0; i < 12; ++i) page.tap('KeyD');
page.tap('Space');
frames(1);
assert.deepStrictEqual([status.lines, status.score], [2, 300]);
assert.deepStrictEqual(lying().map(block => [block.column, block.row]), [[1, 18]]);

// let down on something, it can still be moved for one more fall
put('block');
for (let i = 0; i < 400 && !on(board).resting; ++i) frames(1);
page.tap('KeyA');
assert.strictEqual(on(board).resting, 0);

// more rows: the next level, and faster
const slow = status.gravity;
status.lines = status.next;
frames(1);
assert.strictEqual(status.level, 2);
assert.ok(Math.abs(status.gravity - slow * 0.85) < 1e-9);

// up to the top
for (let row = 3; row <= 18; ++row) lay(7, row);
put('bar');
page.tap('Space');
frames(2);
assert.ok(page.at('current() === states.over'));
page.draw();
page.tap('Space');
frames(1);
assert.ok(page.at('current() === states.title'));
assert.deepStrictEqual([pebbles.length, pieces.length, status.score, status.holding], [0, 0, 0, 0]);

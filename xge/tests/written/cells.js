// cells.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What cells.xml written out as a page must do: the words of snake,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [worm, mole, ball, tally, coins, tail] = ['worm', 'mole', 'ball', 'tally', 'coins', 'tail'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const cell = thing => [thing.column, thing.row];
const cells = things => Array.from(things, cell);

// cells wider than high, and letters with a meaning of their own
near(assert, worm.x, 64);
near(assert, worm.y, 61);
assert.deepStrictEqual(cells(page.at('posts')), [[2, 2]]);
assert.deepStrictEqual(cells(page.at('bars')), [[4, 2]]);

// what follows is found round a corner, the first beside it in reading order
assert.deepStrictEqual(cells(worm.links), [[3, 3], [2, 3], [2, 4]]);

// nothing goes until told, but the ball
frames(30);
assert.deepStrictEqual(cell(worm), [3, 4]);
near(assert, ball.x, 120);

// a coin is taken by whatever comes, and there is another
page.tap('KeyG');
page.tap('KeyD');
frames(45);
assert.deepStrictEqual(cell(worm), [6, 4]);
assert.strictEqual(tally.taken, 1);
assert.strictEqual(coins.length, 1);
assert.strictEqual(tail.length, 4);
assert.strictEqual(worm.links.length, 4);

// the map's edge is touched at each step refused
coins.length = 0;
frames(45);
assert.deepStrictEqual(cell(worm), [8, 4]);
assert.strictEqual(tally.edges, 1);

// the other goes on its own, stopped and told by a post
page.tap('ArrowLeft');
frames(72);
assert.deepStrictEqual(cell(mole), [2, 6]);
page.tap('ArrowUp');
frames(60);
assert.deepStrictEqual(cell(mole), [2, 3]);
assert.ok(mole.speed > 5);
page.draw();

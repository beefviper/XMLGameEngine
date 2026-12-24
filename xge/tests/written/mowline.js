// mowline.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What mowline.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [status, mower, mown, cut, heads, bodies] = ['status', 'mower', 'mown', 'cut', 'heads', 'bodies'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const cell = thing => [thing.column, thing.row];
const step = key => { page.key(key, true); page.key(key, false); };
// The snakes stay where they are from now on.
const parkSnakes = () => {
  for (const snake of [...heads, ...bodies]) snake.direction = undefined;
  heads.forEach(head => { head.timers = []; });
};

page.draw();
page.tap('Digit1');
frames(2);
assert.deepStrictEqual([mown.length, heads.length, bodies.length, cell(mower)], [108, 2, 9, [16, 24]]);
frames(20);
assert.strictEqual(status.mown, 108);
parkSnakes();

// a step at once, a wait, then ten a second, until the key is let go
page.key('KeyA', true);
assert.deepStrictEqual(cell(mower), [15, 24]);
frames(7);
assert.deepStrictEqual(cell(mower), [15, 24]);
frames(1);
assert.deepStrictEqual(cell(mower), [14, 24]);
frames(12);
assert.deepStrictEqual(cell(mower), [12, 24]);
page.key('KeyA', false);
frames(20);
assert.deepStrictEqual(cell(mower), [12, 24]);
assert.strictEqual(cut.length, 0);

// out into the grass it leaves a line, which it cannot cross
step('KeyW');
step('KeyW');
assert.deepStrictEqual([cell(mower), cut.length], [[12, 22], 1]);
step('KeyS');
assert.deepStrictEqual(cell(mower), [12, 22]);
step('KeyD');
step('KeyD');
step('KeyS');
page.takeSounds();
const before = status.score;
assert.deepStrictEqual([cell(mower), cut.length], [[14, 23], 4]);

// back on mown grass: the line, and the one cell it shut off
step('KeyS');
assert.deepStrictEqual([cut.length, mown.length, status.score - before], [0, 108 + 6, 60]);
assert.deepStrictEqual([...page.takeSounds()], ['claim']);
assert.ok(mown.some(patch => patch.column === 13 && patch.row === 23));
page.draw();

// a snake at the mower does nothing on mown grass, and bites in the tall
const visit = () => { mower.touches(mower, heads[0], 'left'); page.frame(1 / 60); };
visit();
assert.ok(page.at('current() === states.playing'));
step('KeyA');
step('KeyW');
step('KeyW');
step('KeyW');
visit();
assert.ok(page.at('current() === states.bitten'));
page.key('KeyA', true);
frames(92);
assert.ok(page.at('current() === states.playing'));
assert.deepStrictEqual([status.lives, cut.length, cell(mower)], [2, 0, [16, 24]]);
page.key('KeyA', false);

// three quarters of it mown: the next meadow, its snakes faster
status.percent = 75;
frames(1);
assert.ok(page.at('current() === states.cleared'));
frames(125);
assert.ok(page.at('current() === states.playing'));
assert.deepStrictEqual([status.level, status.speed, mown.length, heads.length, bodies.length], [2, 7, 108, 2, 9]);
assert.ok(heads.every(head => !head.direction || Math.abs(head.every - 1 / 7) < 1e-9));

// the last mower lost
status.lives = 1;
status.hit = 1;
frames(100);
assert.ok(page.at('current() === states.over'));
page.draw();
page.tap('Space');
frames(1);
assert.ok(page.at('current() === states.title'));
assert.deepStrictEqual([status.lives, status.score], [3, 0]);

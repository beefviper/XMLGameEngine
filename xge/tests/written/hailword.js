// hailword.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Hailword written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [status, stones, roof] = ['status', 'stones', 'roof'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const type = letters => { for (const letter of letters) page.tap(`Key${letter}`); };
const hold = (stone, word, numbers) => Object.assign(stone, { word, begun: false }, numbers);

page.draw();
page.tap('Digit1');
pass(2.65);
page.draw();
assert.strictEqual(stones.length, 1);
const [stone] = stones;
assert.ok(page.at('stoneWords').includes(stone.word));
assert.ok(stone.x >= 16 && stone.x <= 520 && stone.velocityY === 30);

// a letter right is ten points and goes, and those left stay where they were
hold(stone, 'RAIN');
page.draw();
const end = stone.x + stone.width;
type('R');
assert.deepStrictEqual([stone.word, status.score], ['AIN', 10]);
near(assert, stone.x + stone.width, end, 0.01);
type('X');
assert.deepStrictEqual([stone.word, status.score], ['AIN', 10]);

// the word begun takes the keys, however low another is
pass(2.6);
const other = stones[1];
hold(other, 'ALE', { y: 300 });
type('A');
assert.deepStrictEqual([stone.word, other.word], ['IN', 'ALE']);

// its last letter melts it, for fifty more
type('IN');
pass(0.1);
assert.deepStrictEqual([stones.length, status.score, status.melted], [1, 90, 1]);

// of two starting with it, the lowest takes a letter
pass(2.6);
const third = stones[1];
hold(third, 'ACE', { y: 390 });
type('A');
assert.deepStrictEqual([other.word, third.word], ['ALE', 'CE']);

// one that reaches the roof breaks the pane it is over
Object.assign(third, { x: 140, y: 400 });
pass(1);
assert.strictEqual(status.panes, 4);
assert.deepStrictEqual([...roof].map(pane => pane.look), ['whole', 'broken', 'whole', 'whole', 'whole']);
page.draw();

// ten melted: a heavier storm
status.melted = 10;
page.frame(1 / 60);
assert.deepStrictEqual([status.melted, status.storm, status.pace], [0, 2, 36]);
near(assert, status.gap, 2.4, 0.001);

// no letters while it is paused, and the last pane ends the game
page.tap('Pause');
const { score } = status;
type('ABCDEFGHIJKLMNOPQRSTUVWXYZ');
assert.strictEqual(status.score, score);
page.tap('Pause');
status.panes = 1;
Object.assign(stones[0], { y: 405 });
pass(1);
assert.strictEqual(state(), 'over');
page.tap('Space');
assert.deepStrictEqual([state(), stones.length, status.panes], ['title', 0, 5]);

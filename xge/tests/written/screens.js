// screens.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What screens.xml written out as a page must do: the words of volley,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near, browserStorage } = require('./page.js');

const file = process.argv[2];
const storage = browserStorage();
const page = open(file, storage);
const [best, ready, wall, lamp, dot, tally] = ['best', 'ready', 'wall', 'lamp', 'dot', 'tally'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };

// words in quotes and beside numbers, centred by their size
page.draw();
assert.strictEqual(best.words(), "it's 0 `so far`");
assert.strictEqual(best.style.color, 'rgb(255, 214, 170)');
assert.strictEqual(best.style.size, 20);
near(assert, ready.width, 100);
near(assert, ready.x, 100);

// columns and rows, each the same way on from the one before
assert.strictEqual(wall.length, 6);
near(assert, wall[0].x, 182);
near(assert, wall[5].x, 262);
near(assert, wall[5].y, 220);

// after two seconds the timer goes on to the next state, which counts
frames(119);
assert.strictEqual(state(), 'ready');
frames(1);
assert.strictEqual(state(), 'counting');
assert.strictEqual(tally.count, 8);
frames(60);
assert.strictEqual(tally.count, 10);
page.draw();
near(assert, tally.x, 400 - tally.width - 4);

// the lamp is lit by the dot, which comes off it, its number up by two
assert.strictEqual(lamp.look, 'off');
frames(45);
assert.strictEqual(lamp.look, 'on');
assert.strictEqual(dot.touched, 2);
near(assert, dot.velocityX, 100);

// a key of its own, one of the action's verbs changing how fast it goes
page.tap('ArrowDown');
assert.strictEqual(dot.velocityX, 0);
assert.strictEqual(dot.touched, 1);

// at twelve with the lamp on the game starts over, but for what is kept
frames(15);
assert.strictEqual(state(), 'ready');
assert.strictEqual(best.count, 12);
assert.strictEqual(tally.count, 8);
assert.strictEqual(lamp.look, 'off');
assert.strictEqual(dot.touched, 0);
near(assert, dot.x, 195);
near(assert, dot.velocityX, -100);
page.key('ArrowLeft', true);
page.key('ArrowLeft', false);
assert.deepStrictEqual(page.takeSounds(), ['done']);

// the edges give it back only once it has touched something
Object.assign(dot, { x: 389, velocityX: 100, touched: 0 });
page.frame(0.05);
assert.strictEqual(dot.velocityX, 100);
dot.touched = 1;
page.frame(0.05);
assert.strictEqual(dot.velocityX, -100);

// a reset by name starts it whole, wherever it was
page.tap('KeyR');
assert.strictEqual(dot.touched, 0);
near(assert, dot.x, 195);

// back to the state under this one; put in its place there is none under it
page.tap('Escape');
assert.strictEqual(state(), 'ready');
page.tap('Enter');
assert.strictEqual(state(), 'counting');
page.tap('Escape');
assert.strictEqual(state(), 'counting');

// kept until the next visit
page.leave();
assert.strictEqual(open(file, storage).at('best').count, 12);
assert.strictEqual(open(file).at('best').count, 0);
console.log('ok: screens plays');

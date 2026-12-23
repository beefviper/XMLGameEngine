// wicket.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Wicket written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const [status, rabbit, foxes, clover, carrots, northwestupright, northwestacross] =
  ['status', 'rabbit', 'foxes', 'clover', 'carrots', 'northwestupright', 'northwestacross'].map(page.at);
const isPlayed = state => page.at(`current() === states.${state}`);
const middleOf = letter => page.at(`tilesOf(garden, '${letter}')[0]`);
const put = (thing, { x, y }) => Object.assign(thing, {
  x: x - thing.width / 2, y: y - thing.height / 2, velocityX: 0, velocityY: 0, walk: undefined,
});
page.draw();
page.tap('Digit1');
page.draw();
foxes.forEach(fox => { fox.timers = []; fox.walk = undefined; });
const left = () => clover.filter(leaf => leaf.visible).length;
const all = left();

// the rabbit goes on along a lane by itself, eating, and stops at a hedge
put(rabbit, page.at("{ const at = tilesOf(garden, '.')[0]; at; }"));
page.tap('KeyD');
pass(1);
assert.ok(rabbit.velocityX > 0);
assert.ok(left() < all - 1);
assert.strictEqual(status.score, 10 * (all - left()));
const { y } = rabbit;
page.tap('KeyD');
pass(8);
assert.deepStrictEqual([rabbit.y, rabbit.velocityX], [y, 0]);

// told a way it cannot take yet, it takes it at the first tile where it can
page.tap('KeyA');
pass(0.1);
page.tap('KeyS');
assert.ok(rabbit.velocityX < 0);
pass(8);
assert.ok(rabbit.y > y);

// a carrot is worth more
const before = status.score;
clover.forEach(leaf => { leaf.visible = leaf === clover[0]; });
put(clover[0], { x: -100, y: -100 });
put(rabbit, { x: carrots[0].x + 16, y: carrots[0].y + 16 + 32 });
page.tap('KeyW');
pass(0.3);
assert.deepStrictEqual([carrots[0].visible, status.score], [false, before + 100]);

// pushed through, a gate swings round: the other pair of bars is shut to a fox
const looks = () => [northwestupright[0], northwestacross[0]].map(({ look, touchable }) => `${look} ${touchable}`);
assert.deepStrictEqual(looks(), ['bar true', 'open false']);
const fox = foxes[0];
const shut = () => page.at('shutTiles')(fox).size;
const walls = shut();
put(rabbit, { x: northwestupright[0].x + 16, y: northwestupright[0].y - 16 });
page.tap('KeyS');
pass(0.4);
assert.deepStrictEqual(looks(), ['open false', 'bar true']);
assert.strictEqual(shut(), walls);
page.draw();

// a fox told to hunt comes nearer by the lanes, and catches it: a life
const far = () => page.at('stepsTo')(page.at('garden'), page.at('tileUnder(garden, rabbit)'), page.at('shutTiles')(fox))
  .get(`${page.at('tileUnder')(page.at('garden'), fox)}`);
put(rabbit, middleOf('v'));
put(fox, page.at("tilesOf(garden, '.').at(-1)"));
page.at('hunt')(fox, rabbit, 96, { search: true });
const steps = far();
pass(2);
assert.ok(far() < steps, `${far()} steps from ${steps}`);
put(fox, { x: rabbit.x + 16 + 20, y: rabbit.y + 16 });
page.at('hunt')(fox, rabbit, 96, { search: true });
pass(0.3);
assert.ok(isPlayed('caught'));
page.draw();
pass(3);
assert.deepStrictEqual([isPlayed('playing'), status.lives, carrots[0].visible], [true, 2, false]);
assert.strictEqual(rabbit.x, middleOf('@').x - 16);

// the last of the clover: another garden, with all of it
clover[0].visible = false;
pass(0.1);
assert.ok(isPlayed('cleared'));
pass(4);
assert.deepStrictEqual([isPlayed('playing'), status.garden, left(), carrots[0].visible], [true, 2, all, true]);
assert.deepStrictEqual(looks(), ['bar true', 'open false']);

// the game over, and again
status.lives = 0;
pass(0.1);
assert.ok(isPlayed('over'));
page.draw();
page.tap('Space');
pass(0.1);
assert.deepStrictEqual([status.lives, status.score], [3, 0]);

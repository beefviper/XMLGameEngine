// cubehop.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Cube Hop written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [player, pip, pebble, hornet, blocks, balloons] =
  ['player', 'thePip', 'pebble', 'theHornet', 'blocks', 'balloons'].map(page.at);
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const green = () => blocks.filter(block => block.look === 'mossy').length;
// the pebble and the hornet out of the way, and going nowhere
const quiet = () => {
  Object.assign(pebble, { x: 0, y: 0, timers: [] });
  Object.assign(hornet, { x: 0, y: 200, timers: [] });
};
const stand = (thing, block) => Object.assign(thing, {
  x: block.x + 16 - thing.width / 2, y: block.y + 10 - thing.height, leap: undefined,
});
const under = (block, one) => blocks.find(other => other.x === block.x + 16 * one && other.y === block.y + 24);

page.draw();
page.tap('Digit1');
quiet();
page.frame(1 / 60);
const [top] = blocks;
assert.strictEqual(blocks.length, 28);

// a hop is slanting, and rises off the straight way there
page.tap('KeyD');
pass(0.15);
near(assert, pip.x, 128, 0.01);
near(assert, pip.y, 50, 0.01);
near(assert, pip.lift, 10, 0.01);
page.draw();

// no other is begun in the air; the block it lands on grows moss, once
page.tap('KeyA');
pass(0.2);
near(assert, pip.x, 136, 0.01);
assert.deepStrictEqual([pip.lift, pip.look, under(top, 1).look], [0, 'front', 'mossy']);
const { score } = player;
assert.strictEqual(score, 25 * green());

// up is drawn from behind, and to the left the other way round
page.tap('KeyA');
pass(0.35);
near(assert, pip.x, 120, 0.01);
assert.deepStrictEqual([pip.look, pip.toward], ['back', 'left']);
page.draw();
page.tap('KeyD');
pass(0.35);
assert.strictEqual(player.score, 25 * green());
assert.strictEqual(page.at('best').score, player.score);

// off the stack it drops away, and a life with it
stand(pip, blocks.find(block => block.y === top.y + 48 && block.x === top.x + 32));
page.tap('KeyW');
pass(0.35);
assert.strictEqual(state(), 'fell');
page.draw();
pass(1.25);
assert.deepStrictEqual([state(), player.lives, pip.x, pip.y], ['playing', 2, 120, 38]);

// a hornet hatched hops to where Pip is, by the nearest way
quiet();
const last = blocks[blocks.length - 1];
stand(hornet, last);
Object.assign(hornet, { look: 'hornet', hatched: 1 });
page.at("theHornet.timers = [{ look: 'hornet', every: () => 1, run(it) { leapTowards(it, thePip, 16, 24, 0.35, 10); } }]");
const from = { x: hornet.x, y: hornet.y };
pass(1.4);
near(assert, hornet.x, from.x - 16, 0.01);
near(assert, hornet.y, from.y - 24, 0.01);

// a balloon takes Pip back to the top, and the hornet after it is blown away
hornet.timers = [];
const [balloon] = balloons;
const before = player.score;
Object.assign(pip, { x: balloon.x - 2 + 16, y: balloon.y + 24, leap: undefined });
page.tap('KeyA');
pass(0.35);
assert.deepStrictEqual([balloon.look, pip.x, pip.y, hornet.hatched], ['used', 120, 38, 0]);
assert.ok(player.score >= before + 500);

// met by the pebble everything stands still, then a life is lost
quiet();
hornet.timers = [];
page.at('newcomers.add(pebble)');
Object.assign(pebble, { x: pip.x + 4, y: pip.y + 8 });
page.frame(1 / 60);
page.frame(1 / 60);
assert.strictEqual(state(), 'caught');
page.draw();
pass(1.55);
assert.deepStrictEqual([state(), player.lives], ['playing', 1]);

// all of them green is won
quiet();
player.blocks = 27;
stand(pip, blocks.find(block => block.look === 'bare'));
page.at('newcomers.add(thePip)');
pass(0.1);
assert.strictEqual(state(), 'over');
page.draw();

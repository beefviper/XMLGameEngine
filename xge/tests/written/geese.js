// geese.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What geese.xml written out as a page must do: the words of nightwings,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [boat, flag, swan, geese, goslings, crumbs, splashes, tally] =
  ['boat', 'flag', 'swan', 'geese', 'goslings', 'crumbs', 'splashes', 'tally'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const there = () => [...geese].filter(goose => goose.visible);
const evening = () => page.at('scene === scenes.evening');
// a crumb right in front of a thing, that has it in the next frames
const feed = thing => {
  page.at('despawnAll(crumbs)');
  boat.y = thing.y + thing.height / 2 - 10;
  page.at('makeCrumb()').x = thing.x - 8;
  page.frame(1 / 60);
};
page.draw();

// in the morning three swim up and down, and the flag is on the boat
assert.deepStrictEqual([there().length, swan.visible], [3, false]);
assert.deepStrictEqual(there().map(goose => goose.velocityY), [50, -50, 50]);
page.key('KeyS', true);
pass(0.25);
near(assert, boat.y, 170);
assert.deepStrictEqual([flag.x, flag.y], [boat.x + 4, boat.y - 4]);
page.key('KeyS', false);

// one fed leaves three, and five are the most there are
for (const goose of geese) goose.timers = [];
feed(there()[0]);
assert.deepStrictEqual([tally.fed, there().length, goslings.length, crumbs.length], [1, 2, 3, 0]);
feed(there()[0]);
assert.deepStrictEqual([tally.fed, there().length, goslings.length], [2, 1, 5]);

// a gosling by the bow does no harm, one at the middle sinks it
page.at('despawnAll(goslings)');
boat.y = 100;
Object.assign(page.at('makeGosling()'), { x: 35, y: 98, velocityY: 0 });
pass(0.3);
assert.strictEqual(boat.visible, true);
Object.assign(page.at('makeGosling()'), { x: 35, y: 110, velocityY: 0 });
pass(0.2);
assert.deepStrictEqual([boat.visible, splashes.length], [false, 1]);
page.tap('Space');
assert.strictEqual(crumbs.length, 0);
page.draw();
pass(1);
assert.deepStrictEqual([boat.visible, boat.y, splashes.length], [true, 140, 0]);

// in the evening there are six asleep, and a swan
page.at('despawnAll(goslings)');
there()[0].visible = false;
page.frame(1 / 60);
assert.deepStrictEqual([evening(), there().length, swan.visible], [true, 6, true]);
assert.deepStrictEqual(there().map(goose => [goose.x, goose.y]),
  [[330, 60], [356, 60], [330, 112], [356, 112], [330, 164], [356, 164]]);
assert.strictEqual(swan.velocityY, 80);
swan.visible = false;
const [first] = there();
feed(first);
assert.deepStrictEqual([first.look, first.visible, tally.fed], ['awake', true, 2]);
feed(first);
assert.deepStrictEqual([first.visible, tally.fed], [false, 3]);

// and then it is morning again
for (const goose of there()) goose.visible = false;
page.frame(1 / 60);
assert.deepStrictEqual([evening(), there().length, tally.fed], [false, 3, 0]);
page.draw();

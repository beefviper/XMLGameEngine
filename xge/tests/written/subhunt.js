// subhunt.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Sub Hunt written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [boat, subs, status, barrels, mines, plumes, waterline] =
  ['boat', 'subs', 'status', 'barrels', 'mines', 'plumes', 'waterline'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const [lane1, , lane3, lane4] = ['lane1', 'lane2', 'lane3', 'lane4'].map(page.at);
// every submarine far below but these, and nothing in the water
const only = (...these) => {
  for (const sub of subs) Object.assign(sub, { visible: true, y: these.includes(sub) ? sub.y : 100000 });
  page.at('despawnAll(barrels)');
  page.at('despawnAll(mines)');
};
page.draw();

// three to a lane near the top, two to a deep one, the deeper the more they are worth
assert.deepStrictEqual([...lane1].map(sub => [sub.x, sub.y, sub.worth]), [[-60, 170, 20], [240, 170, 20], [540, 170, 20]]);
assert.deepStrictEqual([...lane4].map(sub => [sub.x, sub.y, sub.worth]), [[200, 440, 80], [600, 440, 80]]);
page.tap('Digit1');
assert.deepStrictEqual(page.takeSounds(), ['start']);

// the sonar goes round
page.frame(1 / 60);
assert.strictEqual(page.at('sounds.sonar.tones.length'), 2);
near(assert, page.at('sounds.sonar.ends'), 1.75);

// the boat goes 240 a second, to the side and no further
const from = boat.x;
page.key('KeyD', true);
pass(0.5);
near(assert, boat.x, from + 120, 5);
pass(2);
near(assert, boat.x + boat.width, 800, 1);
page.key('KeyD', false);

// two barrels a time, one off each end, and six at most
page.takeSounds();
page.tap('Space');
assert.deepStrictEqual([...barrels].map(barrel => [barrel.x, barrel.y]), [[boat.x, 92], [boat.x + 78, 92]]);
for (let i = 0; i < 3; ++i) page.tap('Space');
assert.strictEqual(barrels.length, 6);
pass(6);
assert.strictEqual(barrels.length, 0); // out at the bottom

// one that meets a submarine sinks it: its worth, and a plume that goes again
const deep = lane3[0];
only(deep);
status.score = 0;
page.tap('Space');
const barrel = barrels[0];
Object.assign(deep, { x: 300, y: 350 });
Object.assign(barrel, { x: 324, y: 330 });
pass(0.2);
assert.deepStrictEqual([status.score, deep.visible, plumes.length, barrels.includes(barrel)], [60, false, 1, false]);
page.draw();
pass(0.6);
assert.strictEqual(plumes.length, 0);

// the first of those sunk is back in its lane every other second
only();
Object.assign(lane1[1], { visible: false });
pass(2.1);
assert.strictEqual(lane1[1].visible, true);
assert.strictEqual(lane1[1].y, 170);

// a mine goes off at the top of the water, or costs a boat
only();
status.boats = 3;
const early = Object.assign(page.at('makeMine()'), { x: 20, y: waterline.y + 4 });
pass(0.1);
assert.deepStrictEqual([mines.includes(early), status.boats], [false, 3]);
Object.assign(boat, { x: 300 });
const late = Object.assign(page.at('makeMine()'), { x: 340, y: boat.y + boat.height + 1 });
page.at('waterline.y = 1000');
pass(0.1);
assert.deepStrictEqual([mines.includes(late), status.boats], [false, 2]);

// the time runs out, and there is another hunt
status.time = 1;
pass(1.1);
assert.strictEqual(page.at('current() === states.over'), true);
assert.strictEqual(page.at('sounds.sonar.tones.length'), 0);
page.draw();
page.tap('Space');
assert.deepStrictEqual([status.score, status.time, status.boats], [0, 90, 3]);

// left alone, the title plays the demo
pass(20);
assert.strictEqual(page.at('demoPlaying'), true);
assert.ok(status.time < 90);
page.draw();

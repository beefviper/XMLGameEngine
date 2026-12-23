// homefold.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What homefold written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const [lambs, wolf1, wolf2, shepherd, status] = ['lambs', 'wolf1', 'wolf2', 'shepherd', 'status'].map(page.at);
page.draw();
page.tap('Digit1');
frames(1);

// One lamb where it is said and the others in a corner, the wolves far off.
const place = (x, y) => {
  for (const lamb of lambs) Object.assign(lamb, { x: 20, y: 20, velocityX: 0, velocityY: 0 });
  Object.assign(lambs[0], { x, y });
  for (const wolf of [wolf1, wolf2]) Object.assign(wolf, { x: -4000, y: -4000 });
};

// a lamb near the shepherd comes, and stops a step short
place(260, 300);
frames(120);
near(assert, Math.hypot(lambs[0].x + lambs[0].width / 2 - shepherd.x - shepherd.width / 2, lambs[0].y + lambs[0].height / 2 - shepherd.y - shepherd.height / 2), 44, 4);
assert.deepStrictEqual([lambs[1].x, lambs[1].y], [20, 20]);

// a lamb in the fold is safe, and gone from the field
place(700, 300);
lambs[0].velocityX = 100;
frames(5);
assert.deepStrictEqual([status.saved, status.score, lambs[0].visible], [1, 100, false]);

// a taken one is untouchable, sends the others off and is soon gone
Object.assign(lambs[1], { x: 200, y: 100 });
Object.assign(lambs[2], { x: 150, y: 100 });
Object.assign(wolf1, { x: 200, y: 100, velocityX: 10 });
frames(1);
assert.deepStrictEqual([status.lost, lambs[1].look, lambs[1].touchable], [1, 'taken', false]);
assert.ok(lambs[2].velocityX < -50);
assert.ok(wolf1.x < 0);
page.draw();
frames(20);
assert.deepStrictEqual([lambs[1].visible, status.lost], [false, 1]);

// a field cleared brings a new flock and faster wolves; five lost ends it
for (const lamb of lambs) lamb.visible = false;
frames(1);
assert.deepStrictEqual([status.pace, lambs[7].visible, lambs[1].look], [75, true, 'lamb']);
status.lost = 5;
frames(1);
assert.strictEqual(state(), 'over');

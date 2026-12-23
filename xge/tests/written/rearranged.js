// rearranged.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What rearranged.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [top, bottom, spark1, spark2, puck] = ['theTop', 'bottom', 'spark1', 'spark2', 'puck'].map(page.at);

// a place and a speed from the group, one line of it the member's own
near(assert, top.x, 240);
near(assert, bottom.y, 780);
assert.strictEqual(spark1.velocityX, 60);
assert.strictEqual(spark2.velocityX, -60);
near(assert, puck.velocityY, -300);

// one key moves the whole group, to the window's side
page.key('KeyA', true);
page.frame(0.5);
near(assert, top.x, 120);
near(assert, bottom.x, 120);
page.frame(2);
near(assert, top.x, 0);
near(assert, bottom.x, 0);
page.key('KeyA', false);

// a key gives a thing with a speed of its own a speed across, and takes it away
Object.assign(puck, { x: 300, y: 600, velocityX: 0, velocityY: -10 });
page.key('Space', true);
page.frame(0.1);
near(assert, puck.x, 330);
near(assert, puck.y, 599);
page.key('Space', false);
page.frame(0.1);
near(assert, puck.x, 330);

// past the top it starts again, still going where a held key says
page.key('Space', true);
Object.assign(puck, { x: 500, y: 1 });
puck.velocityY = -100;
page.frame(0.02);
near(assert, puck.velocityX, 300);
near(assert, puck.velocityY, -100);
near(assert, puck.y, 392 - 1);
page.key('Space', false);

// off every side
for (const [x, y, velocityX, velocityY] of [[1, 400, -100, 0], [589, 400, 100, 0], [200, 1, 0, -100], [200, 789, 0, 100]]) {
  Object.assign(spark1, { x, y, velocityX, velocityY });
  page.frame(0.02);
  near(assert, spark1.velocityX, -velocityX);
  near(assert, spark1.velocityY, -velocityY);
}

console.log('ok: rearranged plays');

// skiff.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What skiff.xml written out as a page must do: driving, and what is drawn with
// lines, another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [skiff, reef, buoy, vanes, log] = ['skiff', 'reef', 'buoy', 'vanes', 'log'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const put = (thing, x, y, velocityX = 0, velocityY = 0) => Object.assign(thing, { x, y, velocityX, velocityY });
page.draw();

// the current alone draws it down, faster and faster
pass(1);
near(assert, skiff.velocityY, 20, 0.001);
near(assert, skiff.y, 110, 0.05);
near(assert, skiff.velocityX, 0, 0.001);

// turned to the right it is rowed that way; its side pushes are the window's
page.key('ArrowRight', true);
pass(1);
page.key('ArrowRight', false);
near(assert, skiff.heading, 90, 0.001);
put(skiff, 100, 100);
page.key('ArrowUp', true);
pass(0.5);
page.key('ArrowUp', false);
near(assert, skiff.velocityX, 60, 0.001);
near(assert, skiff.velocityY, 10, 0.001);
page.key('KeyA', true);
pass(1);
page.key('KeyD', true);
pass(1);
page.key('KeyA', false);
page.key('KeyD', false);
near(assert, skiff.velocityX, 10, 0.001);

// one key turns both the vanes
page.key('KeyV', true);
pass(0.5);
page.key('KeyV', false);
assert.deepStrictEqual([...vanes].map(vane => Math.round(vane.heading)), [330, 330]);
page.draw();

// down onto the reef, at a slant of half a quarter turn: off it to the left
skiff.heading = 0;
put(skiff, 280, 130, 0, 60);
log.scrapes = 0;
for (let i = 0; i < 90 && log.scrapes === 0; ++i) page.frame(1 / 60);
assert.strictEqual(log.scrapes, 1);
assert.ok(skiff.y < reef.y + 100);
assert.ok(skiff.velocityX < -20, `${skiff.velocityX}`);
near(assert, Math.hypot(skiff.velocityX, skiff.velocityY), Math.hypot(1, 0.5) * 78 / Math.SQRT2, 8);

// it goes by where nothing of the reef is drawn, though within the square it fills
put(skiff, 252, 160, 0, 0);
log.scrapes = 0;
page.frame(1 / 60);
assert.strictEqual(log.scrapes, 0);

// a third of its weight: the buoy goes off faster than the skiff then goes, and
// between them they carry what the skiff did
put(buoy, 200, 60);
put(skiff, 160, 50, 60, 0);
for (let i = 0; i < 90 && buoy.velocityX === 0; ++i) page.frame(1 / 60);
assert.ok(skiff.velocityX > 0 && skiff.velocityX < 60);
assert.ok(buoy.velocityX > skiff.velocityX);
near(assert, 3 * skiff.velocityX + buoy.velocityX, 180, 0.01);
page.draw();

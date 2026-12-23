// crossways.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What crossways.xml written out as a page must do: the same words as
// volley_min.xml, put together another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [bat, wall, puck1, puck2] = ['bat', 'theWall', 'puck1', 'puck2'].map(page.at);

assert.ok(page.html.includes('<title>Cross &amp; ways</title>'));
for (const unused of ['reset', 'between', 'fullscreen', 'press']) {
  assert.ok(!page.script.includes(`function ${unused}`), `${unused} is written and never used`);
}

near(assert, bat.x, 170);
near(assert, bat.y, 560);

// either key of an action, and two ways at once
page.key('ArrowLeft', true);
page.key('Space', true);
page.frame(0.1);
near(assert, bat.x, 150);
near(assert, bat.y, 550);
page.key('ArrowLeft', false);
page.key('Space', false);
page.key('KeyA', true);
for (let i = 0; i < 20; ++i) page.frame(0.1);
near(assert, bat.x, 0);
page.key('KeyA', false);

// a member's rule about anything it touches, from any side: the wall's under side
Object.assign(puck1, { x: 195, y: 218, velocityX: 0, velocityY: -100 });
Object.assign(puck2, { x: 20, y: 20, velocityX: 0, velocityY: 0 });
page.frame(0.2);
near(assert, puck1.velocityX, 0);
near(assert, puck1.velocityY, 100);
near(assert, puck1.y, 218);
near(assert, wall.y, 200);

// the painted line has no <collisions>, so nothing meets it
Object.assign(puck1, { x: 50, y: 280, velocityX: 0, velocityY: 100 });
page.frame(0.5);
near(assert, puck1.y, 330);

// two of a group meeting: both have the rule
Object.assign(puck1, { x: 100, y: 300, velocityX: 50, velocityY: 0 });
Object.assign(puck2, { x: 120, y: 300, velocityX: -50, velocityY: 0 });
page.frame(0.2);
near(assert, puck1.velocityX, -50);
near(assert, puck2.velocityX, 50);
near(assert, puck1.x, 100);
near(assert, puck2.x, 120);

console.log('ok: crossways plays');

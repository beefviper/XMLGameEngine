// skyshield.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Sky Shield written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [meteors, salvo, more, most, hamlets, tower, trail2, sight, flares, shields, status, message] =
  ['meteors', 'salvo', 'more', 'most', 'hamlets', 'tower', 'trail2', 'sight', 'flares', 'shields', 'status', 'message'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const there = list => [...list].filter(thing => thing.visible).length;
const away = () => { for (const meteor of meteors) meteor.y = -500; };
page.draw();

// four fall in the first shower, from above the sky
page.tap('Digit1');
assert.deepStrictEqual([there(salvo), there(more), there(most)], [4, 0, 0]);
assert.ok([...meteors].every(({ x, y }) => x >= 10 && x <= 630 && y >= -600 && y <= -10));
near(assert, salvo[0].velocityY, 48);

// each makes for the nearest hamlet still there, turned the way it goes
Object.assign(salvo[0], { x: 300, y: 100 });
hamlets[2].visible = false;
pass(0.3);
const across = hamlets[3].x + 14 - salvo[0].x - 7.5;
const down = hamlets[3].y + 7 - salvo[0].y - 7.5;
near(assert, Math.hypot(salvo[0].velocityX, salvo[0].velocityY), 48);
near(assert, salvo[0].velocityX / salvo[0].velocityY, across / down, 1e-3);
near(assert, Math.tan(salvo[0].heading * Math.PI / 180), -across / down, 1e-3);

// one that lands takes the hamlet, and starts above again as it was
Object.assign(salvo[0], { x: hamlets[3].x + 5, y: hamlets[3].y - 14, velocityX: 0, velocityY: 48, heading: 180 });
pass(0.1);
assert.deepStrictEqual([hamlets[3].visible, status.spent, salvo[0].heading, salvo[0].y < 0], [false, 1, 180, true]);

// a flare flies to where the sight is, the line behind it, and opens there
away();
Object.assign(sight, { x: 100, y: 100 });
pass(0.1);
page.tap('Space');
near(assert, Math.hypot(flares[0].velocityX, flares[0].velocityY), 420, 1e-3);
assert.ok(flares[0].velocityX < 0);
assert.strictEqual(trail2.ends()[1], undefined);
page.tap('Space');
page.tap('Space');
page.tap('Space');
assert.strictEqual(flares.length, 3);
assert.strictEqual(trail2.ends()[0], tower);
assert.strictEqual(trail2.ends()[1], flares[1]);
page.draw();
while (flares.length === 3) page.frame(1 / 60);
assert.ok(shields.length >= 1);
near(assert, shields[0].x + 27, 107, 15);

// it burns what falls into its light, and is gone when it has faded
pass(0.3);
const [shield] = shields;
Object.assign(salvo[1], { x: shield.x + 20, y: shield.y - 25, velocityX: 0, velocityY: 48, heading: 180 });
page.frame(1 / 60);
assert.strictEqual(status.score, 0);
Object.assign(salvo[1], { y: shield.y - 16, velocityY: 300 });
pass(0.1);
assert.deepStrictEqual([status.score, status.spent, salvo[1].y < 0], [25, 2, true]);
pass(1);
assert.deepStrictEqual([shields.length, flares.length], [0, 0]);

// the sight stops at the sides
page.key('KeyA', true);
pass(1);
near(assert, sight.x, 0);
page.key('KeyA', false);

// more of them in the second shower and the third, and faster
status.spent = 13;
page.frame(1 / 60);
assert.deepStrictEqual([page.at('wave.name'), status.spent, there(more), there(most)], ['wave2', 1, 2, 0]);
near(assert, salvo[0].velocityY, 66);
assert.strictEqual(salvo[0].look, 'wave2');
status.spent = 18;
page.frame(1 / 60);
assert.deepStrictEqual([there(meteors), page.at('wave.name')], [8, 'wave3']);
status.spent = 24;
page.frame(1 / 60);
assert.strictEqual(message.look, 'won');

// again from the start; no hamlet left loses
page.tap('Space');
page.tap('Digit1');
assert.deepStrictEqual([there(meteors), there(hamlets), status.score], [4, 6, 0]);
for (const hamlet of hamlets) hamlet.visible = false;
page.frame(1 / 60);
assert.strictEqual(message.look, 'lost');
page.draw();

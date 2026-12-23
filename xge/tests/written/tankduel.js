// tankduel.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Tank Duel written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [tank1, tank2, walls, winner] = ['tank1', 'tank2', 'walls', 'winner'].map(page.at);
const playing = () => page.at('states.playing === current()');
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const rest = tank => Object.assign(tank, { velocityX: 0, velocityY: 0 });
page.draw();
page.tap('Digit1');
assert.ok(playing());

// it drives the way it points, up to the speed its drag allows, and rolls out
page.key('KeyW', true);
page.frame(1 / 60);
assert.ok(page.at("humming.has('engine')"));
pass(0.5);
near(assert, tank1.velocityX, 1080 * 0.07 / Math.LN2, 1);
near(assert, tank1.velocityY, 0, 0.001);
page.key('KeyW', false);
page.frame(1 / 60);
assert.ok(!page.at("humming.has('engine')"));
pass(1);
near(assert, tank1.velocityX, 0, 0.1);

// it turns on the spot, half a turn a second
page.key('KeyD', true);
pass(0.5);
page.key('KeyD', false);
near(assert, tank1.heading, 180, 0.01);
page.draw();

// into a log it goes back, square to the side it met
Object.assign(tank2, { x: walls[0].x + 30, y: walls[0].y + 40, heading: 270, velocityX: 0, velocityY: 0 });
page.key('ArrowUp', true);
let back = false;
for (let i = 0; i < 60 && !back; ++i) {
  page.frame(1 / 60);
  back = tank2.velocityX > 0;
}
assert.ok(back);
near(assert, tank2.velocityY, 0, 0.01);
page.key('ArrowUp', false);

// a shell flies the way the gun points and knocks the one it hits that way
Object.assign(rest(tank1), { x: 60, y: 150, heading: 0 });
Object.assign(rest(tank2), { x: 60, y: 20, heading: 90 });
page.key('KeyF', true);
page.key('KeyF', false);
page.tap('KeyF');
assert.strictEqual(page.at('shell1s').length, 1);
for (let i = 0; i < 60 && tank1.hits === 0; ++i) page.frame(1 / 60);
assert.deepStrictEqual([tank1.hits, tank2.hits, page.at('shell1s').length], [1, 0, 0]);
assert.ok(tank2.velocityY < -50);
pass(1);
assert.ok(tank2.y >= -0.01);

// paused, nothing hums and nothing moves
page.key('KeyW', true);
page.tap('Pause');
const { x, y } = tank1;
pass(0.2);
assert.deepStrictEqual([tank1.x, tank1.y, page.at("humming.has('engine')")], [x, y, false]);
page.tap('Pause');
page.key('KeyW', false);

// two minutes in, the one with more hits wins
pass(121);
assert.ok(page.at('states.over === current()'));
page.frame(1 / 60);
assert.strictEqual(winner.look, 'orange');
page.draw();
page.tap('Space');
assert.deepStrictEqual([tank1.hits, tank1.heading, tank1.x], [0, 90, 40]);

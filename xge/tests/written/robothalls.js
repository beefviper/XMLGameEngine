// robothalls.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Robot Halls written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [player, robots, doors, warden, bullets, shots, icon, lives] =
  ['thePlayer', 'robots', 'doors', 'warden', 'bullets', 'robotshots', 'liveicon', 'lives'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const there = () => [...robots].filter(robot => robot.visible);
const room = () => page.at('Object.keys(rooms).find(name => rooms[name] === room)');
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const walls = () => [...page.at('[posts, acrosses, downs, norths, wests].map(list => list.length)')];
const hold = (key, seconds) => {
  page.key(key, true);
  pass(seconds);
  page.key(key, false);
};

// the first room, as its rows show it, and what stands in it
page.draw();
page.tap('Digit1');
page.draw();
assert.deepStrictEqual([room(), there().length, warden.visible], ['room1', 3, false]);
assert.deepStrictEqual(walls().slice(3), [1, 1]);
assert.deepStrictEqual([icon.x, icon.y], [568 - lives.width - 30, 8]);
for (const robot of robots) robot.timers = [];

// a key walks and turns at once, and the shot goes the way last walked, one at a time
assert.strictEqual(player.look, 'down');
hold('KeyD', 0.25);
near(assert, player.x, 51);
assert.strictEqual(player.look, 'right');
page.tap('Space');
page.tap('Space');
assert.deepStrictEqual([bullets.length, bullets[0].velocityX, bullets[0].velocityY], [1, 480, 0]);
page.at('despawnAll(bullets)');
page.key('KeyD', true);
page.key('KeyW', true);
page.tap('Space');
near(assert, bullets[0].velocityX, 480 * Math.SQRT1_2);
near(assert, bullets[0].velocityY, -480 * Math.SQRT1_2);
assert.strictEqual(player.look, 'up');
page.key('KeyW', false);
page.key('KeyD', false);
page.at('despawnAll(bullets)');

// out at the west: the next room has its own walls and robots, the scout comes in at
// the other side, and that doorway is shut
const before = walls();
Object.assign(player, { x: 12, y: 233 });
hold('KeyA', 0.2);
assert.deepStrictEqual([room(), player.depth, there().length], ['room2', 1, 4]);
assert.deepStrictEqual([...doors].map(door => door.visible), [false, false, false, true]);
assert.ok(player.x > 500);
assert.notDeepStrictEqual(walls(), before);
for (const robot of robots) robot.timers = [];

// a robot fires at the scout only along a line, and not through a wall
const robot = there()[0];
const see = () => page.at('canSee')(robot, player, page.at('[...posts, ...acrosses, ...downs]'));
const lined = () => page.at('aimLined')(robot, player, 8);
Object.assign(robot, { x: 70, y: 200 });
Object.assign(player, { x: 90, y: 300 });
assert.ok(!lined());
Object.assign(player, { x: 72, y: 230 });
assert.deepStrictEqual([see(), lined()], [true, true]);
assert.deepStrictEqual([robot.aim.x, robot.aim.y], [0, 1]);
const wall = page.at('acrosses').find(one => one.y > 100 && one.y < 400);
Object.assign(robot, { x: wall.x + 40, y: wall.y - 40 });
Object.assign(player, { x: wall.x + 40, y: wall.y + 30 });
assert.deepStrictEqual([see(), lined()], [false, true]);

// two robots that meet are wrecked, fifty each; none left: ten more for each, and the
// warden comes, faster
Object.assign(player, { x: 500, y: 230 });
player.score = 0;
player.kills = 0;
const [one, other, ...rest] = there();
Object.assign(one, { x: 400, y: 100 });
Object.assign(other, { x: 420, y: 100, velocityX: -60 });
pass(0.5);
assert.deepStrictEqual([player.score, there().length], [100, 2]);
for (const left of rest) page.at('robotDestroyed')(left);
pass(0.05);
assert.deepStrictEqual([player.score, player.kills, warden.visible, warden.speed], [240, 0, true, 120]);

// a wall costs a life: all stands still while the scout flashes, and then it goes on
player.y = 60;
hold('KeyW', 0.2);
assert.deepStrictEqual([state(), player.visible], ['zapped', false]);
pass(1.5);
assert.deepStrictEqual([state(), player.visible, player.lives], ['playing', true, 2]);

// the last one, and a new game starts in the first room
player.lives = 0;
pass(0.05);
assert.strictEqual(state(), 'over');
page.tap('Space');
page.tap('Digit1');
assert.deepStrictEqual([state(), room(), player.lives, player.score, player.depth, there().length, shots.length], ['playing', 'room1', 3, 0, 0, 3, 0]);

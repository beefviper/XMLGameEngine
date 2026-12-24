// voiddrift.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Void Drift written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [ship, shards, hunter, smallhunter, centre] = ['ship', 'shards', 'hunter', 'smallhunter', 'centre'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const medium = () => [...page.at('[...mediumAs, ...mediumBs, ...mediumCs]')];
const small = () => [...page.at('[...smallAs, ...smallBs, ...smallCs]')];
// a new game, the shards standing in a row at the top
const start = () => {
  page.at('newGame')();
  page.tap('Digit1');
  page.frame(1 / 60);
  shards.forEach((shard, i) => Object.assign(shard, { x: 20 + 200 * i, y: 20, velocityX: 0, velocityY: 0 }));
  page.draw();
};

page.draw();
assert.strictEqual(state(), 'title');

// the engine pushes it the way it is turned, with a flame, and lets it coast on
start();
near(assert, ship.x + ship.width / 2, 400, 0.01);
page.key('KeyD', true);
pass(0.25);
page.key('KeyD', false);
near(assert, ship.heading, 60, 0.01);
ship.heading = 90;
assert.strictEqual(ship.look, 'coasting');
page.key('KeyW', true);
pass(0.5);
assert.strictEqual(ship.look, 'burning');
page.draw();
page.key('KeyW', false);
pass(1 / 60);
assert.strictEqual(ship.look, 'coasting');
assert.ok(ship.velocityX > 100);
near(assert, ship.velocityY, 0, 0.01);
const speed = ship.velocityX;
pass(0.57); // half its speed is gone by then
near(assert, ship.velocityX, speed / 2, 1);

// a shot cracks a big shard into two, and each of those into two more, the
// shapes in turn
start();
Object.assign(shards[0], { x: 370, y: 150 });
page.tap('Space');
pass(0.5);
assert.strictEqual(shards[0].visible, false);
assert.strictEqual(ship.score, 20);
assert.deepStrictEqual(medium().map(shard => shard.kind), ['mediumA', 'mediumB']);
const [one, other] = medium();
Object.assign(one, { x: 385, y: 150, velocityX: 0, velocityY: 0 });
Object.assign(other, { x: 100, y: 400, velocityX: 0, velocityY: 0 });
page.tap('Space');
pass(0.5);
assert.strictEqual(ship.score, 70);
assert.strictEqual(medium().length, 1);
assert.deepStrictEqual(small().map(shard => shard.kind), ['smallA', 'smallB']);

// four shots at most, each gone after a second
start();
for (let i = 0; i < 6; ++i) page.tap('Space');
assert.strictEqual(page.at('shots').length, 4);
pass(1.1);
assert.strictEqual(page.at('shots').length, 0);

// a ship that is hit leaves a wreck, and comes back when nothing is near the middle
start();
Object.assign(shards[0], { x: ship.x + 10, y: ship.y, velocityX: 30 });
pass(2 / 60);
assert.strictEqual(ship.visible, false);
assert.strictEqual(ship.lives, 2);
assert.strictEqual(page.at('wrecks').length, 1);
assert.ok(centre.visible);
page.draw();
medium().forEach(shard => Object.assign(shard, { x: 400, y: 300, velocityX: 0, velocityY: 0 }));
pass(3);
assert.strictEqual(page.at('wrecks').length, 0);
assert.strictEqual(ship.visible, false);
medium().forEach((shard, i) => Object.assign(shard, { x: 60 + 100 * i, y: 500 }));
pass(0.1);
assert.strictEqual(ship.visible, true);
assert.strictEqual(centre.visible, false);

// the big hunter while the score is low, the small one once it is high; the small
// one leads the ship
start();
Object.assign(page.at('hunting'), { due: 1, luck: 0.5 });
pass(2 / 60);
assert.ok(hunter.visible && !smallhunter.visible);
start();
ship.score = 30000;
ship.next = 1e9;
Object.assign(page.at('hunting'), { due: 1, luck: 0.5 });
pass(3 / 60);
assert.ok(!hunter.visible && smallhunter.visible);
Object.assign(smallhunter, { x: 100, y: 400, velocityX: 0, velocityY: 0 });
Object.assign(ship, { x: 600, y: 383.5, velocityX: 0, velocityY: -100 });
page.at('aim(smallhunter, whereMet(smallhunter, ship, 300))');
near(assert, smallhunter.aim.y, -1 / 3, 0.001);

// one shot of the small hunter's cracks a shard for nobody
Object.assign(shards[1], { x: 300, y: 300 });
const shot = page.at('makeHuntershot()');
Object.assign(shot, { x: 330, y: 380, velocityX: 0, velocityY: -300 });
ship.y = 500;
pass(0.3);
assert.strictEqual(shards[1].visible, false);
assert.strictEqual(ship.score, 30000);

// over with the last ship, and the best score kept
ship.lives = 0;
pass(2 / 60);
assert.strictEqual(state(), 'over');
assert.strictEqual(page.at('best').score, 30000);
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');

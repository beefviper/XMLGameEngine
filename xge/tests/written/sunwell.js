// sunwell.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What sunwell written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const [ship1, ship2, star, torpedo1s] = ['ship1', 'ship2', 'star', 'torpedo1s'].map(page.at);
page.draw();
page.tap('Digit2');
frames(60);

// the ships go round the star, phased out for a second and a half
assert.deepStrictEqual([ship1.look, ship1.touchable], ['phased', false]);
frames(40);
assert.deepStrictEqual([ship1.look, ship1.touchable], ['ship', true]);
const across = ship1.x + ship1.width / 2 - star.x - star.width / 2;
const down = ship1.y + ship1.height / 2 - star.y - star.height / 2;
near(assert, Math.hypot(across, down), 200, 25);
assert.ok(down < -100);
page.draw();

// a torpedo is pulled off its way, and is gone after its time
Object.assign(ship1, { x: 200, y: 400, heading: 0 });
page.tap('KeyF');
frames(2);
assert.strictEqual(torpedo1s.length, 1);
const [torpedo] = torpedo1s;
const { velocityX } = torpedo;
assert.ok(torpedo.velocityY < -290);
frames(20);
assert.ok(torpedo.velocityX > velocityX + 10);
frames(90);
assert.strictEqual(torpedo1s.length, 0);

// a ship in the star scores for the other and starts again phased out
const hits = ship2.hits;
Object.assign(ship1, { x: star.x - 40, y: star.y, velocityX: 200, velocityY: 0, heading: 90, look: 'ship', touchable: true });
for (let i = 0; i < 30 && ship2.hits === hits; ++i) frames(1);
assert.strictEqual(ship2.hits, hits + 1);
assert.deepStrictEqual([ship1.look, ship1.touchable, ship1.heading], ['phased', false, 0]);
near(assert, ship1.velocityY, -110, 2);

// the fifth ends it
ship2.hits = 5;
frames(1);
assert.strictEqual(state(), 'over');
page.draw();

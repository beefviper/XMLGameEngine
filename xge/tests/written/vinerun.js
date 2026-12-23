// vinerun.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Vine Run written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [ivy, status, wheels, hippos, ladder] = ['ivy', 'status', 'wheels', 'hippos', 'ladder'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const screen = () => page.at('Object.keys(screens).find(name => screens[name] === screen)');
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const enter = page.at('enterScreen');
const hold = (code, seconds) => {
  page.key(code, true);
  pass(seconds);
  page.key(code, false);
};
const put = (x, y) => Object.assign(ivy, { x, y });
const ground = 300 - 32;
const crypt = 440 - 32;

page.draw();
page.tap('Digit1');
page.draw();
assert.deepStrictEqual([state(), screen()], ['playing', 'screen1']);
pass(0.2);
assert.strictEqual(ivy.y, ground);

// a jump is as high as it says, comes down again, and is not steered on the way
put(100, ground);
wheels.forEach(wheel => { wheel.x = 500; });
page.key('KeyD', true);
page.frame(1 / 60);
page.key('Space', true);
let highest = ground;
for (let i = 0; i < 40; ++i) {
  if (i === 10) page.key('KeyD', false);
  page.frame(1 / 60);
  highest = Math.min(highest, ivy.y);
}
page.key('Space', false);
near(assert, ground - highest, 48, 0.5);
assert.strictEqual(ivy.y, ground);
near(assert, ivy.x, 100 + 150 * 2 * Math.sqrt(2 * 48 / 1440), 5);
const landed = ivy.x;
pass(0.2);
assert.strictEqual(ivy.x, landed);

// a wheel knocks her back and costs points
wheels[0].x = ivy.x + 30;
wheels[1].x = 600;
pass(0.2);
assert.strictEqual(status.score, 1950);
near(assert, ivy.x, landed - 24);

// a relic is worth what its screen says, and is gone for good
wheels.forEach(wheel => { wheel.x = 200; });
put(550, ground);
hold('KeyD', 0.2);
assert.deepStrictEqual([status.score, status.found], [3950, 1]);
hold('KeyD', 0.4);
assert.strictEqual(screen(), 'screen2');
assert.ok(ivy.x < 100);
enter('screen1');
assert.strictEqual(page.at('screen1Treasure').visible, false);

// a shut hippo is ground, an open one is not
enter('screen3');
put(hippos[0].x + 7, hippos[0].y - 34);
page.at('startTimers')(hippos[0]);
pass(0.5);
assert.strictEqual(ivy.y, hippos[0].y - 32);
assert.strictEqual(state(), 'playing');
pass(3);
assert.strictEqual(state(), 'caught');
pass(1.6);
assert.deepStrictEqual([state(), status.lives, ivy.x], ['playing', 2, 24]);

// the ladder: on at the top, in line with it, held where no key is, off at the bottom, and up again
enter('screen4');
put(305, ground);
pass(0.1);
hold('KeyS', 0.5);
assert.strictEqual(ivy.x, ladder.x + 2);
near(assert, ivy.y, ground + 60, 2);
const hung = ivy.y;
page.tap('Space');
pass(0.3);
assert.strictEqual(ivy.y, hung);
hold('KeyS', 0.9);
assert.deepStrictEqual([ivy.y, ivy.climbing], [crypt, false]);
hold('KeyW', 1.3);
assert.deepStrictEqual([ivy.y, ivy.climbing], [ground, false]);

// the fourth relic wins; the best score is that of the frame before
status.found = 3;
put(550, crypt);
hold('KeyD', 0.3);
assert.deepStrictEqual([state(), page.at('message').look], ['over', 'won']);
assert.strictEqual(page.at('best').score, 3950);
page.draw();
page.tap('Space');
assert.deepStrictEqual([state(), status.score, status.found], ['title', 2000, 0]);

// crumbs.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// What Crumbs written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [mouse, ginger, smoke, patch, socks, cats, status, mode, schedule, treat, crumbs, cheese, basket] =
  ['theMouse', 'ginger', 'smoke', 'patch', 'socks', 'cats', 'status', 'mode', 'schedule', 'treat', 'crumbs', 'cheese', 'basket'].map(page.at);
const pass = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const middle = thing => [thing.x + thing.width / 2, thing.y + thing.height / 2];
const putOn = (thing, other) => {
  const [x, y] = middle(other);
  Object.assign(thing, { x: x - thing.width / 2, y: y - thing.height / 2 });
};
// two that stand still do not touch
const moveOnto = other => {
  putOn(mouse, other);
  Object.assign(mouse, { velocityX: 1, walk: undefined });
};
const looks = () => [...cats].map(cat => cat.look);

// GET READY first, then the mouse sets off to the left
page.draw();
page.tap('Digit1');
assert.strictEqual(state(), 'ready');
assert.deepStrictEqual([crumbs.length + cheese.length, status.lives, schedule.has.length], [284, 3, 7]);
const from = mouse.x;
pass(4.4);
assert.strictEqual(state(), 'playing');
assert.ok(mouse.x < from && mouse.velocityX === -120 && mouse.heading === 270);

// a crumb eaten counts, and is gone
pass(0.3);
assert.ok(status.score >= 10 && status.score === 10 * status.eaten);
assert.strictEqual([...crumbs].filter(crumb => !crumb.visible).length, status.eaten);

// Smoke comes out of the basket after a second, up through the flap to above it; the
// other two wait there
const isIn = cat => cat.y > page.at('flap')[0].y - cat.height / 2;
assert.deepStrictEqual([...cats].map(isIn), [false, true, true, true]);
pass(2.5);
assert.deepStrictEqual([...cats].map(isIn), [false, false, true, true]);

// the waves: scatter to its own corner for 7 seconds, then after the mouse, turning
// round as it changes
assert.deepStrictEqual([mode.look, ginger.walk.quarry === page.at('topright')], ['scatter', true]);
status.lives = 9;
let way;
for (let i = 0; i < 420 && mode.look === 'scatter'; ++i) {
  way = ginger.facing;
  Object.assign(mouse, { x: 208, y: 400, velocityX: 0, velocityY: 0, walk: undefined });
  page.frame(1 / 60);
}
assert.deepStrictEqual([mode.look, schedule.has.length, ginger.walk.quarry === mouse], ['chase', 6, true]);
assert.strictEqual(ginger.facing, page.at('back')[way]);

// each makes for the mouse its own way: four tiles in front of it, two in front doubled
// from Ginger, and to its corner when near
const goal = cat => [...page.at('goalOf')(cat)];
page.at('modeChase')(mode);
mouse.facing = 'left';
const [x, y] = middle(mouse);
assert.deepStrictEqual(goal(ginger), [x, y]);
assert.deepStrictEqual(goal(smoke), [x - 64, y]);
const [gingerX, gingerY] = middle(ginger);
assert.deepStrictEqual(goal(patch), [2 * (x - 32) - gingerX, 2 * y - gingerY]);
const [socksX, socksY] = [socks.x, socks.y];
putOn(socks, mouse);
socks.y -= 100;
assert.deepStrictEqual(goal(socks), middle(page.at('bottomleft')));
socks.y -= 60;
assert.deepStrictEqual(goal(socks), [x, y]);
Object.assign(socks, { x: socksX, y: socksY });

// slow in the tunnel, as fast again out of it
Object.assign(ginger, { x: 40, y: page.at('tunnel')[0].y - ginger.height / 2 + 0.5, velocityX: -1, velocityY: 0, facing: 'left' });
page.frame(1 / 60);
near(assert, ginger.velocityX, -status.pace / 2);

// cheese: the cats turn blue and slow, and each caught is worth twice the one before
Object.assign(ginger, { x: 14, y: 60 });
moveOnto(cheese[0]);
page.frame(1 / 60);
assert.deepStrictEqual(looks(), ['scared', 'scared', 'scared', 'scared']);
page.frame(1 / 60);
near(assert, Math.hypot(ginger.velocityX, ginger.velocityY), 60);
let before = status.score;
for (const [cat, worth] of [[ginger, 200], [smoke, 400]]) {
  moveOnto(cat);
  page.frame(1 / 60);
  assert.strictEqual(status.score - before >= worth && cat.look, 'eyes');
  before = status.score;
}

// only its eyes hurry home, and there it is a cat again that goes back out
let back = 0;
while (ginger.look === 'eyes' && back++ < 600) {
  Object.assign(mouse, { x: 208, y: 400, walk: undefined, velocityX: 0, velocityY: 0 });
  page.frame(1 / 60);
}
assert.ok(back < 600 && ginger.look === 'normal' && ginger.onPath);

// the treat shows with 204 left, and is worth 100 in the first round
const eat = left => {
  const there = [...crumbs, ...cheese].filter(one => one.visible);
  there.slice(left).forEach(one => { one.visible = false; });
};
eat(204);
page.frame(1 / 60);
assert.strictEqual(treat.look, 'cookie');
for (const cat of cats) cat.look = 'eyes';
before = status.score;
moveOnto(treat);
page.frame(1 / 60);
assert.deepStrictEqual([status.score - before, treat.look], [100, 'none']);

// caught: everything stands still while the mouse spins, then a life is gone and
// all are back in their places
for (const cat of cats) page.at('become')(cat, 'normal');
const { lives } = status;
moveOnto(ginger);
page.frame(1 / 60);
page.draw();
assert.strictEqual(state(), 'dying');
assert.ok(!mouse.visible);
pass(1.85);
assert.deepStrictEqual([state(), status.lives, mouse.visible, status.eaten], ['caught', lives - 1, true, 0]);
assert.deepStrictEqual([schedule.has.length, mode.look], [7, 'scatter']);
near(assert, ginger.x, ginger.home.x);

// none left: the next round, faster, scared for less, the later waves
pass(2.1);
eat(0);
page.frame(1 / 60);
assert.deepStrictEqual([status.round, status.pace, status.fright, schedule.has.length], [2, 116.25, 5, 5]);
assert.ok([...crumbs, ...cheese].every(one => one.visible) && state() === 'caught');

// the last life
pass(2.1);
status.lives = 1;
moveOnto(ginger);
pass(2);
assert.strictEqual(state(), 'over');
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.ok(page.at('best').score >= before);
assert.ok(basket.visible);

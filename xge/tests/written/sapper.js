// sapper.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Sapper written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const [status, sapper, guards, kegs, earth, ladders, spades, door, floors] =
  ['status', 'sapper', 'guards', 'kegs', 'earth', 'ladders', 'spades', 'door', 'floors'].map(page.at);
const isPlayed = state => page.at(`current() === states.${state}`);
const tileOf = thing => [...page.at('tileUnder')(floors, thing)];
const put = (thing, column, row) => Object.assign(thing, {
  x: floors.x + column * 32, y: floors.y + row * 32, velocityX: 0, velocityY: 0, walk: undefined,
});
const has = (list, column, row) => list.some(thing => `${tileOf(thing)}` === `${[column, row]}`);
const away = () => guards.forEach(guard => { guard.visible = false; });
page.draw();
page.tap('Digit1');
page.draw();
away();

// on a floor it stands, walks while a key is down, and stops
const [column, row] = tileOf(sapper);
pass(0.5);
assert.deepStrictEqual(tileOf(sapper), [column, row]);
page.key('KeyD', true);
pass(0.5);
assert.ok(sapper.velocityX > 0);
page.key('KeyD', false);
pass(0.1);
assert.strictEqual(sapper.velocityX, 0);

// with nothing under it, it falls to the next floor, told to go or not
const isFree = (across, down) => !has(earth, across, down) && !has(ladders, across, down) && !has(page.at('stone'), across, down);
const under = earth.filter(lump => [[5, 1], [5, 2]].some(tile => `${tile}` === `${tileOf(lump)}`));
under.forEach(lump => { lump.touchable = false; });
put(sapper, 5, 0);
pass(0.2);
assert.strictEqual(sapper.velocityY, 160);
pass(1);
const [across, down] = tileOf(sapper);
assert.deepStrictEqual([across, down, sapper.velocityY], [5, 3, 0]);
under.forEach(lump => { lump.touchable = true; });

// up a ladder, but not up from where there is none
const foot = ladders.map(tileOf).find(([at, rung]) => !has(ladders, at, rung + 1) && has(ladders, at, rung - 1));
put(sapper, ...foot);
page.key('KeyW', true);
pass(1);
page.key('KeyW', false);
assert.ok(tileOf(sapper)[1] < foot[1]);
put(sapper, across, down);
page.key('KeyW', true);
pass(0.5);
page.key('KeyW', false);
assert.deepStrictEqual(tileOf(sapper), [across, down]);

// digging: the earth beside it is gone, and a guard walks into the hole
const place = earth.map(tileOf).find(([at, floor]) => at > 3 && [0, 1, 2].every(i => has(earth, at - i, floor) && isFree(at - i, floor - 1)));
const [hole, floor] = place;
put(sapper, hole - 1, floor - 1);
page.tap('KeyE');
assert.strictEqual(spades.length, 1);
pass(0.2);
const lump = earth.find(thing => `${tileOf(thing)}` === `${place}`);
assert.deepStrictEqual([lump.look, lump.touchable, spades.length], ['dug', false, 0]);
page.draw();
const [guard] = guards;
guard.visible = true;
guard.timers = [];
put(guard, hole, floor - 1);
pass(1);
assert.deepStrictEqual(tileOf(guard), [hole, floor]);

// the sapper walks over its head
page.key('KeyD', true);
pass(0.34);
page.key('KeyD', false);
pass(0.1);
assert.deepStrictEqual(tileOf(sapper), [hole, floor - 1]);
put(sapper, hole - 1, floor - 1);

// filled in again the earth buries it: points, and it is back at its barracks
const { score } = status;
pass(5);
assert.deepStrictEqual([lump.look, lump.touchable, status.score], ['whole', true, score + 300]);
assert.notDeepStrictEqual(tileOf(guard), [hole, floor]);

// a guard finds its way by the ladders
away();
guard.visible = true;
page.at('hunt')(guard, sapper, 96, { search: true });
for (let i = 0; i < 60 && isPlayed('playing'); ++i) pass(0.5);
assert.ok(isPlayed('caught'));
page.draw();
pass(3);
assert.deepStrictEqual([isPlayed('playing'), status.lives], [true, 2]);

// every keg taken opens the door, and that is the way to the next fort
guards.forEach(one => { one.visible = false; });
kegs.forEach(keg => { keg.visible = false; });
pass(0.1);
assert.strictEqual(door.look, 'open');
Object.assign(sapper, { x: door.x - 2, y: door.y });
page.key('KeyD', true);
pass(0.2);
page.key('KeyD', false);
pass(4);
assert.deepStrictEqual([isPlayed('playing'), status.fort, kegs.every(keg => keg.visible), door.look], [true, 2, true, 'shut']);

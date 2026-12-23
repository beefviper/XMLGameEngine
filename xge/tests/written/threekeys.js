// threekeys.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Three Keys written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [hero, sword, sunkey, moonkey, starkey, sundoor, lump, moss, magpie, eastexit] =
  ['hero', 'sword', 'sunkey', 'moonkey', 'starkey', 'sundoor', 'lump', 'moss', 'magpie', 'eastexit'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const room = () => page.at('Object.keys(rooms).find(name => rooms[name] === room)');
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const enter = page.at('enterRoom');
const hold = (code, seconds) => {
  page.key(code, true);
  pass(seconds);
  page.key(code, false);
};
const put = (x, y) => Object.assign(hero, { x, y });

page.draw();
page.tap('Digit1');
page.draw();
assert.deepStrictEqual([state(), room()], ['playing', 'suntower']);
assert.strictEqual(eastexit.unseen, true);

// what is taken goes along by where it was touched, one thing at a time, and stays put down
put(sword.x + sword.width + 20, sword.y);
hold('KeyA', 0.2);
assert.strictEqual(hero.carried, sword);
hold('KeyD', 0.5);
near(assert, sword.x - hero.x, hero.held.x);
page.tap('Space');
assert.strictEqual(hero.carried, undefined);
const left = sword.x;
hold('KeyD', 0.2);
assert.strictEqual(sword.x, left);
hold('KeyA', 0.4);
assert.strictEqual(hero.carried, sword);

// the tower is a wall where it is drawn: beside its spire there is nothing
put(200, 40);
hold('KeyD', 0.2);
near(assert, hero.x, 236);
put(310, 240);
hold('KeyW', 1);
near(assert, hero.y, 200);
hold('KeyS', 0.1);
near(assert, hero.y, 218);

// out at the east into the meadow, the sword along; Lump wakes when the hero is near
put(600, 300);
hold('KeyD', 0.3);
assert.deepStrictEqual([room(), sword.visible, sundoor.visible, eastexit.visible], ['meadow', true, false, true]);
assert.ok(hero.x < 60);
assert.strictEqual(lump.look, 'asleep');
put(330, 200);
pass(0.1);
assert.deepStrictEqual([lump.look, lump.awake], ['awake', 1]);
pass(0.5);
assert.ok(lump.x < 420);

// the sword slays it
Object.assign(sword, { x: lump.x + 5, y: lump.y + 5 });
hero.carried = undefined;
pass(0.1);
assert.strictEqual(lump.visible, false);

// the magpie takes what it meets, and lets it go now and then
Object.assign(magpie, { x: sunkey.x - 40, y: sunkey.y - 5, velocityX: 110, velocityY: 0 });
put(100, 440);
pass(0.5);
assert.strictEqual(magpie.carried, sunkey);
pass(5);
assert.strictEqual(magpie.carried, undefined);

// what a room had when it was left it still has
const dropped = [sword.x, sword.y];
enter('marsh');
assert.deepStrictEqual([sword.visible, sunkey.visible, moonkey.visible], [false, false, true]);
pass(1);
enter('meadow');
assert.deepStrictEqual([sword.visible, sunkey.visible, moonkey.visible, lump.visible], [true, true, false, false]);
assert.deepStrictEqual([sword.x, sword.y], dropped);

// in the reeds nobody is seen
enter('ford');
put(310, 330);
pass(0.2);
assert.strictEqual(moss.look, 'asleep');
put(310, 275);
pass(0.2);
assert.strictEqual(moss.look, 'awake');

// the key opens its door, and the star key brought home wins
enter('suntower');
put(315, 260);
hero.carried = sunkey;
hero.held = { x: -8, y: -12 };
page.at('rooms.meadow').things = page.at('rooms.meadow').things.filter(thing => thing !== sunkey);
page.at('room').things = [...page.at('room').things, sunkey];
sunkey.visible = true;
hold('KeyW', 0.4);
assert.deepStrictEqual([sundoor.visible, sunkey.visible], [false, true]);
page.tap('Space');
enter('crypt');
put(starkey.x + 5, starkey.y + 40);
hold('KeyW', 0.2);
assert.strictEqual(hero.carried, starkey);
enter('hall');
put(315, 300);
hold('KeyW', 0.1);
assert.deepStrictEqual([state(), page.at('message.look')], ['over', 'won']);

// and a new game has every thing back in its room
page.tap('Space');
page.tap('Digit1');
assert.deepStrictEqual([room(), sundoor.visible, sword.visible, hero.carried], ['suntower', true, true, undefined]);
enter('meadow');
assert.deepStrictEqual([lump.visible, lump.look, lump.awake, sunkey.visible, eastexit.visible], [true, 'asleep', 0, true, true]);

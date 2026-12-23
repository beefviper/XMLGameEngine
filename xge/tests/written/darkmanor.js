// darkmanor.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What Dark Manor written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [player, key, entrance, walls, creatures, floor2Rat, floor2Moth, door, piece, draughts] =
  ['player', 'key', 'entrance', 'walls', '[...rat, ...moth, ...shade]', 'floor2Rat', 'floor2Moth', 'floor2Door', 'piece1', 'draught'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const floor = () => page.at('Object.keys(floors).find(name => floors[name] === floor)');
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const litWalls = () => [...walls].filter(wall => wall.lit).length;
const hold = (code, seconds) => {
  page.key(code, true);
  pass(seconds);
  page.key(code, false);
};
const put = (x, y) => Object.assign(player, { x, y });

page.draw();
page.tap('Digit1');
page.draw();
assert.deepStrictEqual([state(), floor()], ['playing', 'floor1']);
for (const one of [...creatures, ...draughts]) one.timers = [];

// a candle lights the walls near it, a match many more, and it burns down
page.frame(1 / 60);
const byCandle = litWalls();
assert.ok(byCandle > 0 && byCandle < walls.length);
page.tap('Space');
page.frame(1 / 60);
assert.ok(litWalls() > byCandle);
assert.strictEqual(player.matches, 1);
pass(10);
assert.strictEqual(litWalls(), byCandle);

// a wall stops the player, whose keys move nothing more until one is let go
page.key('ArrowLeft', true);
page.key('ArrowUp', true);
pass(3);
const { x, y } = player;
pass(0.5);
assert.deepStrictEqual([player.x, player.y], [x, y]);
page.key('ArrowLeft', false);
pass(0.1);
assert.ok(player.y < y);
page.key('ArrowUp', false);

// a light finds nothing on the floors above
put(piece.x + 25, piece.y);
pass(0.1);
assert.strictEqual(piece.lit, false);

// the key comes along up the stairs, and what is there stands as it did
put(key.x - 60, key.y);
hold('KeyD', 0.5);
assert.strictEqual(player.carried, key);
const [stairs] = page.at('stairs');
put(stairs.x - 40, stairs.y + 10);
hold('KeyD', 0.5);
assert.deepStrictEqual([floor(), key.visible, entrance.visible], ['floor2', true, false]);
assert.deepStrictEqual([floor2Rat.visible, floor2Moth.visible, door.visible], [true, true, true]);
assert.strictEqual(walls[0].look, 'floor2');
pass(0.1);
near(assert, key.y - player.y, player.held.y);

// it opens the door of the room, where a part of the locket is seen from then on
put(door.x + 40, door.y + 15);
hold('KeyA', 1);
assert.strictEqual(door.visible, false);
put(door.x - 5, door.y + 15);
page.tap('Space');
pass(0.1);
assert.strictEqual(piece.lit, true);
put(piece.x + 60, piece.y);
hold('KeyA', 0.8);
assert.deepStrictEqual([player.parts, piece.visible], [1, false]);

// a creature costs a life and goes back where it came from
const home = [floor2Rat.x, floor2Rat.y];
put(600, 300);
Object.assign(floor2Rat, { x: 570, y: 300, velocityX: 120 });
pass(0.3);
assert.deepStrictEqual([player.lives, player.look], [8, 'scared']);
assert.deepStrictEqual([floor2Rat.x, floor2Rat.y], home);

// down again: the first floor is as it was left, and so is the second after it
const [down] = page.at('downstairs');
put(down.x + 60, down.y + 10);
hold('KeyA', 1);
assert.deepStrictEqual([floor(), entrance.visible, floor2Rat.visible], ['floor1', true, false]);
put(stairs.x - 40, stairs.y + 10);
hold('KeyD', 0.5);
assert.deepStrictEqual([floor(), door.visible, piece.visible], ['floor2', false, false]);

// the whole locket at the entrance wins, and a new game has everything back
page.at('enterFloor')('floor1');
player.parts = 3;
put(entrance.x, entrance.y - 30);
pass(0.1);
assert.deepStrictEqual([state(), page.at('message.look')], ['over', 'won']);
page.tap('Space');
page.tap('Digit1');
assert.deepStrictEqual([floor(), player.parts, player.lives, key.visible, player.carried], ['floor1', 0, 9, true, undefined]);
page.at('enterFloor')('floor2');
assert.deepStrictEqual([door.visible, piece.visible, piece.lit], [true, true, false]);

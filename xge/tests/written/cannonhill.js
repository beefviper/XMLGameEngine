// cannonhill.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// Cannon Hill written out as a page, played: a barrel is raised and a shot charged and let
// go, the shell cuts a hole in the hill, a hit wins a point and the next field, a cannon
// falls into what is dug under it, and the computer finds the other cannon by itself.
'use strict';

const assert = require('assert').strict;
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const { at } = page;
const tap = name => page.tap(name);
const key = (name, down) => page.key(name, down);
const frame = seconds => page.frame(seconds);
const stateIs = name => at(`current() === states.${name}`);
const wait = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) frame(1 / 60); };
const until = (holds, seconds) => {
  for (let i = 0; i < seconds * 60 && !at(holds); ++i) frame(1 / 60);
  assert.ok(at(holds), holds);
};
const hold = (name, seconds) => {
  key(name, true);
  wait(seconds);
  key(name, false);
};
// what of the hill is there in a column, by the row its top is in
const topAt = x => at(`pixelRows(ground.picture).findIndex(row => row[${x}] === '*')`);

// two players: the cannons on their ground, each barrel on its cannon
tap('Digit2');
assert.ok(stateIs('playing'));
wait(0.1);
assert.equal(at('field.next'), 'field2');
near(assert, at('cannon1.y + cannon1.height'), 440, 0.5);
near(assert, at('cannon2.y + cannon2.height'), 430, 0.5);
near(assert, at('barrel1.y + barrel1.height / 2'), at('cannon1.y'), 0.5);
assert.deepEqual([...at('barrels.map(({ look }) => look)')], ['ready', 'idle']);
assert.equal(at('barrel1.heading'), 45);
assert.equal(at('barrel2.heading'), 315);

// it is raised no further than straight up, and the other is left alone
hold('KeyW', 0.5);
near(assert, at('barrel1.elevation'), 75, 1.1);
near(assert, at('barrel1.heading'), 90 - at('barrel1.elevation'));
hold('KeyW', 1);
assert.equal(at('barrel1.elevation'), 90);
hold('KeyS', 0.75);
near(assert, at('barrel1.elevation'), 45, 1.1);
assert.equal(at('barrel2.elevation'), 45);

// a shot into the hill: it goes along the barrel, falls, and leaves a hole and a blast
at('table.wind = 3');
page.takeSounds();
hold('Space', 0.5);
near(assert, at('barrel1.last'), 22.5, 1);
assert.equal(at('barrel1.power'), 0);
assert.equal(at('table.look'), 'flying');
assert.equal(at('shells.length'), 1);
near(assert, at('shells[0].velocityX'), at('barrel1.last * speed * sine(barrel1.heading)'), 1);
const across = at('shells[0].velocityX');
wait(0.2);
near(assert, at('shells[0].velocityX'), across + 3 * 14.4 * 0.2, 0.01);
until('blasts.length === 1', 3);
const hit = Math.round(at('blasts[0].x + blasts[0].width / 2'));
assert.equal(at('shells.length'), 0);
assert.ok(at('ground.picture !== pictures.groundField1'));
assert.ok(page.takeSounds().length > 0);
assert.ok(hit > 110 && hit < 380);
assert.ok(topAt(hit) > at(`pictures.groundField1.rows.findIndex(row => row[${hit}] === '*')`) + 5);

// once the blast is out it is the other's turn
until("table.look === 'aiming'", 1);
assert.deepEqual([...at('barrels.map(({ look }) => look)')], ['idle', 'ready']);
hold('ArrowUp', 0.25);
near(assert, at('barrel2.elevation'), 60, 1.1);
assert.ok(at('barrel1.elevation') < 50);

// one off the side is over without a blast
at('Object.assign(barrel2, { power: 100, elevation: 45 })');
key('Space', true);
key('Space', false);
until("table.look === 'aiming' && barrel1.turn === 1", 8);
assert.equal(at('blasts.length'), 0);

// dug under, a cannon falls until it is on the ground again
const stood = at('cannon1.y');
at('makeHole(ground, { x: cannon1.x - 12, y: cannon1.y - 6, width: 44, height: 44 }, 26, 0)');
wait(1);
assert.ok(at('cannon1.y') > stood + 8);
const rests = at('cannon1.y');
wait(0.5);
near(assert, at('cannon1.y'), rests, 0.6);
near(assert, at('barrel1.y + barrel1.height / 2'), at('cannon1.y'), 0.6);

// a shell on the other cannon: a point, shown a moment, then the next field, whole
const drop = () => at("shells.length || spawn(makeShell(), cannon2, { y: cannon2.y - 40, velocityX: 0, velocityY: 200 }); table.look = 'flying'");
drop();
until('current() === states.point', 1);
assert.equal(at('table.score1'), 1);
page.draw();
until('current() === states.playing', 2);
wait(0.1);
assert.equal(at('field.next'), 'field3');
assert.ok(at('ground.picture === pictures.groundField2'));
near(assert, at('cannon1.y + cannon1.height'), 470, 0.5);

// two more win the game, and space starts another, its hills whole
drop();
until('current() === states.point', 1);
until('current() === states.playing', 2);
assert.equal(at('field.next'), undefined);
wait(0.1);
drop();
until('current() === states.over', 4);
assert.equal(at('winner.words?.() ?? winner.looks[winner.look].words()'), 'PLAYER 1 WINS');
page.draw();
tap('Space');
assert.ok(stateIs('title'));
assert.equal(at('table.score1'), 0);
assert.ok(at('ground.picture === pictures.groundField1'));

// nobody plays: the computer aims and shoots for both, and hits where there is no wind
tap('Digit0');
at('table.wind = 0; barrel1.miss = 1');
until('shells.length === 1', 4);
near(assert, at('barrel1.elevation'), at('barrel1.aim'), 1.1);
near(assert, at('barrel1.last'), at('barrel1.want'), 1.5);
until('table.score1 === 1', 8);

// against the computer, a person's keys do nothing on its turn
at('newGame()');
tap('Digit1');
wait(0.1);
hold('Space', 0.2);
until("table.look === 'aiming' && barrel2.turn === 1", 8);
const aimed = at('barrel1.elevation');
hold('KeyS', 0.3);
assert.ok(at('barrel2.elevation') > 45);
assert.equal(at('barrel1.elevation'), aimed);
until('shells.length === 1', 4);

// swarmdive.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// Swarm Dive written out as a page, played: the swarm flies in and sways, a diver swings
// and stings, a dragonfly is lost, and two players take turns, each with a swarm of their
// own, and write their letters into the table.
'use strict';

const assert = require('assert').strict;
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const { at } = page;
const tap = name => page.tap(name);
const frame = seconds => page.frame(seconds);
const stateIs = name => at(`current() === states.${name}`);
const wait = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) frame(1 / 60); };

// on the title: the table, and the motes that drift down
assert.ok(stateIs('title'));
assert.equal(at('table[0].words()'), 'AAA 0');
const mote = at('motes[0].y');
wait(1);
near(assert, at('motes[0].y'), mote + 30);

// the swarm flies in, a row after another, to its places, which sway
page.takeSounds();
tap('Digit1');
assert.ok(stateIs('playing'));
assert.ok(page.takeSounds().length > 0);
wait(0.1);
assert.ok(at('swarm.every(one => one.onPath)'));
wait(7);
assert.ok(at('swarm.every(one => !one.onPath && one.x === one.home.x && one.y === one.home.y)'));
assert.equal(at('drones2[1].x - drones2[0].x'), 40);
const swayed = at('drones2[0].x');
wait(0.5);
assert.notEqual(at('drones2[0].x'), swayed);

// what is shot in its place pays little
at('for (const one of swarm) for (const timer of one.timers) timer.left = 1000');
const shoot = one => {
  at(`Object.assign(dragonfly, { x: ${one}.x, y: ${one}.y + 60 })`);
  tap('Space');
  wait(0.3);
};
shoot('drones3[0]');
assert.equal(at('drones3[0].visible'), false);
assert.equal(at('dragonfly.score'), 30);
assert.equal(at('best.score'), 30);

// a queen dives with the two guards nearest her, stings as she comes and then pays more
at('Object.assign(dragonfly, { x: 20, y: 583, visible: false }); queenDive(queens[0])');
assert.equal(at('guards.filter(one => one.onPath).length'), 2);
wait(1.5);
assert.equal(at('queens[0].pays'), 150);
assert.ok(at('stings.length') > 0);
assert.ok(at('queens[0].y') > 100);
wait(5);
assert.equal(at('queens[0].onPath'), undefined);
assert.equal(at('queens[0].pays'), 60); // back from the top

// a dragonfly hit: its wreck, then the next one
at('dragonfly.visible = true; dragonflyLose(dragonfly)');
assert.equal(at('dragonfly.visible'), false);
assert.equal(at('wrecks.length'), 1);
wait(1.3);
assert.equal(at('dragonfly.visible'), true);
assert.equal(at('dragonfly.lives'), 2);
assert.ok(stateIs('playing')); // alone: no other's turn

// the whole swarm shot down: the next one is on its way at once
at('for (const one of swarm) one.visible = false');
frame(1 / 60);
assert.ok(at('swarm.every(one => one.visible && one.onPath)'));

// two players, each a game of their own
at('newGame()');
tap('Digit2');
assert.ok(stateIs('player1'));
wait(2.1);
assert.ok(stateIs('playing'));
at('dragonfly.score = 500; queens[0].visible = false; dragonflyLose(dragonfly)');
wait(1.3);
assert.ok(stateIs('player2'));
assert.equal(at('dragonfly.score'), 0);
assert.equal(at('dragonfly.lives'), 3);
assert.equal(at('queens[0].visible'), true);
tap('Space');
at('dragonfly.score = 90; dragonfly.lives = 1; dragonflyLose(dragonfly)');
wait(1.3);

// the second is out: its letters go in the table, and the first plays on
assert.ok(stateIs('initial1'));
assert.equal(at('entry.score'), 90);
tap('KeyW');
tap('KeyW');
tap('Space');
assert.ok(stateIs('initial2'));
tap('KeyS');
tap('KeyD');
tap('Space');
assert.ok(stateIs('player1'));
assert.equal(at('table[0].words()'), 'CZA 90');
assert.equal(at('table[1].words()'), 'AAA 0');
assert.equal(at('dragonfly.score'), 500);
assert.equal(at('dragonfly.lives'), 2);
assert.equal(at('queens[0].visible'), false);
wait(2.1);

// and the first out too: a better score goes above, and there is a new game
at('dragonfly.lives = 1; dragonflyLose(dragonfly)');
wait(1.3);
assert.ok(stateIs('initial1'));
tap('Space');
tap('Space');
tap('Space');
assert.ok(stateIs('title'));
assert.deepEqual([...at('table.map(one => one.score)')], [500, 90, 0, 0, 0]);
assert.equal(at('best.score'), 500);

// paused, all stand still
tap('Digit1');
wait(1);
tap('Pause');
const still = at('queens[0].y');
wait(1);
assert.equal(at('queens[0].y'), still);
tap('Pause');
assert.ok(stateIs('playing'));

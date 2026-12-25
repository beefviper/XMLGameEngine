// cellarpests.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// What Cellar Pests written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [tam, bess, beetles, rats, frogs, coins, newCoins, bang, downed, message] =
  ['tam', 'bess', 'beetles', 'rats', 'frogs', 'coins', 'newCoins', 'bang', 'downed', 'message'].map(page.at);
const key = (name, down) => page.key(name, down);
const tap = name => page.tap(name);
const wait = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const until = (what, seconds) => {
  for (let i = 0; i < seconds * 60 && !what(); ++i) page.frame(1 / 60);
  assert.ok(what(), String(what));
};
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const phase = () => page.at('phase.name');
const seen = things => [...things].filter(thing => thing.visible).length;
const put = (thing, x, y, velocityX = 0, velocityY = 0) =>
  Object.assign(thing, { x, y, velocityX, velocityY });
const away = () => { for (const pest of beetles) if (pest.visible) put(pest, 200, 54); };

// one player: Bess is out, and no pest has come yet
tap('Digit1');
assert.equal(state(), 'playing');
assert.equal(bess.visible, false);
assert.equal(seen(beetles), 0);

// he skids into a walk and out of one, and looks the way he goes
wait(0.1);
key('KeyA', true);
wait(0.05);
assert.ok(tam.velocityX < 0 && tam.velocityX > -75);
wait(0.6);
near(assert, tam.velocityX, -75, 0.01);
assert.equal(tam.toward, 'left');
key('KeyA', false);
wait(0.05);
assert.ok(tam.velocityX < 0);
wait(0.6);
assert.equal(tam.velocityX, 0);

// the first beetle out of its spout walks to the right
until(() => seen(beetles) === 1, 1);
const [beetle] = beetles;
assert.equal(beetle.look, 'walking');
near(assert, beetle.velocityX, 30, 0.01);

// a bump from below turns it over through the shelf, and it lies there
put(tam, 34, 192);
put(beetle, 30, 150, 30);
wait(0.05);
tap('KeyW');
until(() => beetle.look === 'flipped', 0.5);
assert.ok(beetle.velocityY < 0);
until(() => beetle.velocityX === 0, 0.5);
assert.equal(beetle.y, 150);

// one bumped too far along the shelf is left alone
until(() => tam.grounded, 1);
put(beetle, 70, 150, 30);
beetle.look = 'walking';
tap('KeyW');
until(() => tam.velocityY > 0, 0.5);
assert.equal(beetle.look, 'walking');

// left on its back it gets up by itself, faster and in other colors
until(() => tam.grounded, 1);
put(beetle, 30, 150, 30);
wait(0.05);
tap('KeyW');
until(() => beetle.look === 'flipped', 0.5);
wait(7.5);
assert.equal(beetle.look, 'flipped');
until(() => beetle.look === 'walking', 1);
assert.equal(beetle.speed, 45);
assert.ok(beetle.palette === page.at('palettes.angry'));

// on its back it is kicked off for points, and a coin comes out of a spout
away();
until(() => tam.grounded, 1);
beetle.look = 'flipped';
beetle.down = 1;
put(beetle, 60, 198);
put(tam, 58, 192);
until(() => beetle.look === 'kicked', 0.1);
assert.equal(tam.score, 800);
assert.equal(newCoins.length, 1);
until(() => !beetle.visible, 1);
assert.equal(page.at('tally.kicked'), 1);

// the coin runs along the shelf, falls off its end, and is worth as much
until(() => newCoins[0].x > 97, 5);
until(() => newCoins[0].y > 60, 0.5);
put(newCoins[0], tam.x, tam.y);
wait(0.05);
assert.equal(newCoins.length, 0);
assert.equal(tam.score, 1600);

// the BANG turns over what stands on a floor, and wears down
until(() => beetles[1].visible, 10);
away();
beetles[1].look = 'walking';
wait(0.1);
put(tam, 122, 192);
tap('KeyW');
until(() => bang.look === 'two', 0.5);
assert.equal(beetles[1].look, 'flipped');

// caught, everything waits while he goes over; then he is back, blinking
until(() => tam.grounded, 1);
away();
put(tam, 50, 192);
beetles[1].look = 'walking';
put(beetles[1], 50, 198, 30);
until(() => state() === 'down', 0.1);
assert.equal(tam.visible, false);
assert.ok(downed.visible);
until(() => state() === 'playing', 2);
assert.equal(tam.lives, 2);
assert.equal(tam.visible, true);
assert.ok(tam.blink > 1.9);
near(assert, tam.x, 88, 1);

// while he blinks nothing hurts him
put(tam, 50, 192);
beetles[1].look = 'walking';
put(beetles[1], 50, 198, 30);
wait(0.5);
assert.equal(state(), 'playing');
away();
wait(2);
assert.equal(tam.blink, 0);

// what reaches the pipe at the bottom comes out at the top again
beetles[1].look = 'walking';
put(tam, 122, 192);
put(beetles[1], 4, 198, -30);
until(() => beetles[1].y < 60, 0.5);

// enough of them kicked, the next phase; the third is a rush for coins
away();
page.at('tally').kicked = 4;
wait(0.05);
assert.equal(phase(), 'phase2');
page.at('tally').kicked = 10;
wait(0.05);
assert.equal(phase(), 'phase3');
assert.equal(seen(coins), 10);
const before = tam.score;
put(tam, coins[0].x, coins[0].y);
wait(0.05);
assert.equal(seen(coins), 9);
assert.equal(tam.score, before + 800);
until(() => phase() === 'phase4', 21);
assert.equal(seen(coins), 0);

// a rat is angry at the first bump, and over at the second
until(() => rats[0].visible, 2);
for (const look of ['mad', 'flipped']) {
  put(tam, 34, 192);
  put(rats[0], 30, 150, 30);
  until(() => tam.grounded, 0.5);
  tap('KeyW');
  until(() => rats[0].look === look, 0.5);
  until(() => tam.grounded, 1);
  until(() => rats[0].grounded, 1);
}

// frogs hop along, and the last kick wins
page.at('tally').kicked = 14;
wait(0.05);
page.at('tally').kicked = 20;
wait(0.05);
assert.equal(phase(), 'phase6');
until(() => frogs[0].visible, 2);
until(() => frogs[0].y < 50, 2);
until(() => frogs[0].grounded, 1);
near(assert, frogs[0].velocityX, 30, 0.01);
page.at('tally').kicked = 24;
wait(0.05);
assert.equal(state(), 'over');
assert.equal(message.look, 'won');

// two players: Bess in her own colors, by her own keys; one is out, the other plays on
tap('Space');
assert.equal(state(), 'title');
tap('Digit2');
wait(0.1);
assert.equal(bess.visible, true);
assert.equal(bess.lives, 3);
assert.ok(bess.palette === page.at('palettes.bess'));
key('ArrowRight', true);
wait(0.3);
key('ArrowRight', false);
assert.ok(bess.velocityX > 0);
assert.equal(tam.velocityX, 0);
tam.lives = 0;
wait(0.1);
assert.equal(tam.visible, false);
assert.equal(state(), 'playing');
bess.lives = 0;
wait(0.1);
assert.equal(state(), 'over');
assert.equal(message.look, 'lost');

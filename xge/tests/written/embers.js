// embers.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Embers written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [imp, pail, embers, message] = ['imp', 'thePail', 'embers', 'message'].map(page.at);
const playing = () => page.at('current() === states.playing');
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
page.draw();

page.key('Digit1', true);
page.key('Digit1', false);
assert.ok(playing());
near(assert, Math.abs(imp.velocityX), 150);
near(assert, imp.y + imp.height, 104);

// an ember from under the imp once its time is up, flickering as it falls
pass(0.68);
assert.strictEqual(embers.length, 0);
pass(0.05);
assert.strictEqual(embers.length, 1);
near(assert, embers[0].velocityY, 150);
near(assert, embers[0].x + 12, imp.x + 24, 12);
const shown = () => page.at('animations.ember.frames.indexOf(pictureOf(embers[0]))');
embers[0].shown = 0;
assert.strictEqual(shown(), 0);
pass(0.12);
assert.strictEqual(shown(), 1);

// caught: gone, and worth what the wave says
embers[0].x = pail.x + 20;
embers[0].y = pail.y - 25;
page.takeSounds();
page.frame(1 / 60);
assert.strictEqual(pail.score, 1);
assert.ok(page.takeSounds().includes('hiss'));

// one on the ground puts them all out and costs a pail, one alone
const lose = () => {
  page.at('for (let i = 0; i < 3; ++i) fire(makeEmber(), imp)');
  embers[0].y = 580;
  for (let i = 0; i < 6 && embers.length; ++i) page.frame(1 / 60);
};
page.takeSounds();
lose();
assert.deepStrictEqual([embers.length, pail.pails, pail.look, pail.height], [0, 2, 'two', 35]);

// ten at most
page.at('for (let i = 0; i < 20; ++i) fire(makeEmber(), imp)');
assert.strictEqual(embers.length, 10);

// the next wave is quicker, and starts with none
pail.score = 10;
page.frame(1 / 60);
assert.ok(page.at('wave === waves.wave2'));
near(assert, Math.abs(imp.velocityX), 180);
assert.strictEqual(embers.length, 0);

// only the last one wins
page.at("enterWave('wave8')");
pail.score = 2900;
page.frame(1 / 60);
assert.ok(page.at('current() === states.over'));
assert.strictEqual(message.look, 'won');
page.key('Space', true);
page.key('Space', false);
page.key('Digit1', true);
page.key('Digit1', false);
assert.deepStrictEqual([pail.pails, pail.look, pail.score], [3, 'three', 0]);

// with no pail left it is over
lose();
lose();
assert.ok(playing());
lose();
assert.ok(page.at('current() === states.over'));
assert.strictEqual(message.look, 'lost');

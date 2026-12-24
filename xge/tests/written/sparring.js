// sparring.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What sparring written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const start = () => {
  const page = open(process.argv[2]);
  page.draw();
  page.tap('Digit1');
  return page;
};
const frames = (page, count) => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };

// a jab reaches only while the arm is out, and scores and shoves back whom it hits
{
  const page = start();
  const [boxer1, boxer2] = ['boxer1', 'boxer2'].map(page.at);
  boxer1.x = 365;
  page.tap('KeyW');
  assert.strictEqual(boxer1.look, 'jab');
  frames(page, 3);
  assert.strictEqual(boxer1.points, 0);
  frames(page, 2);
  assert.deepStrictEqual([boxer1.points, boxer2.look, boxer2.x], [1, 'reeling', 430]);
  page.draw();

  // each goes back to its guard, and one hit is one point
  frames(page, 30);
  assert.deepStrictEqual([boxer1.look, boxer2.look, boxer1.points], ['guard', 'guard', 1]);
}

// a guard costs no point but is shoved back all the same
{
  const page = start();
  const [boxer1, boxer2] = ['boxer1', 'boxer2'].map(page.at);
  boxer1.x = 365;
  page.tap('ArrowDown');
  page.tap('KeyW');
  frames(page, 6);
  assert.deepStrictEqual([boxer1.points, boxer2.look, boxer2.x], [0, 'guarding', 430]);
}

// one that walks into the other stops there until its key goes down again
{
  const page = start();
  const [boxer1, boxer2] = ['boxer1', 'boxer2'].map(page.at);
  boxer1.x = 370;
  page.key('KeyD', true);
  frames(page, 60);
  assert.ok(boxer1.x < boxer2.x - 16);
  assert.strictEqual(boxer1.velocityX, 0);
}

// two that walk into each other push apart, and none leaves the ring
{
  const page = start();
  const [boxer1, boxer2] = ['boxer1', 'boxer2'].map(page.at);
  boxer1.x = 0;
  boxer2.x = 60;
  page.key('ArrowLeft', true);
  for (let i = 0; i < 60; ++i) {
    frames(page, 1);
    assert.ok(boxer1.x >= 0 && boxer2.x > boxer1.x, `${boxer1.x} ${boxer2.x}`);
  }
}

// ten points win
{
  const page = start();
  page.at('boxer2').points = 10;
  frames(page, 1);
  assert.ok(page.at('current() === states.over'));
  assert.strictEqual(page.at('winner.look'), 'player2');
  near(assert, page.at('boxer2.points'), 10);

  // and the next match begins at none
  page.draw();
  page.tap('Space');
  page.tap('Digit1');
  assert.deepStrictEqual([page.at('current() === states.playing'), page.at('boxer2.points')], [true, 0]);
}

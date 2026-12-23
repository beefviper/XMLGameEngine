// volley.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What volley.xml written out as a page must do: the title's choices, the
// serve, the paddles, the points, a pause, game over, the computer, what is
// kept and the demo. The page shares no code with the engine, so this checks
// what happens, not every frame.

'use strict';

const assert = require('assert');
const { open, near, browserStorage } = require('./page.js');

const file = process.argv[2];
const sixtieth = 1 / 60;
const speedOf = ball => Math.hypot(ball.velocityX, ball.velocityY);

let opened = 0;
function game(...taps) {
  const page = open(file);
  // each its own serve, the same in every run
  page.at(`random = seeded(${++opened})`);
  page.at('newGame()');
  const names = ['ball', 'paddle1', 'paddle2', 'computer', 'score1', 'score2'];
  const things = Object.fromEntries(names.map(name => [name, page.at(name)]));
  const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
  const frames = count => { for (let i = 0; i < count; ++i) page.frame(sixtieth); };
  taps.forEach(key => page.tap(key));
  return { page, ...things, state, frames };
}

const checks = {
  'the title chooses how well the computer plays and who plays'() {
    const { page, computer, state } = game();
    assert.strictEqual(state(), 'title');
    assert.strictEqual(computer.look, 'easy');
    page.tap('KeyD');
    assert.strictEqual(computer.look, 'smart');
    page.tap('KeyA');
    assert.strictEqual(computer.look, 'easy');
    for (const [key, people] of [['Digit1', 1], ['Numpad2', 2], ['Digit0', 0]]) {
      const started = game(key);
      assert.strictEqual(started.state(), 'playing');
      assert.strictEqual(started.page.at('people'), people);
    }
  },

  'words are placed by their size, and again when that changes'() {
    const { page, computer, paddle1, score1, score2 } = game();
    page.draw();
    near(assert, computer.x + computer.width / 2, 640);
    near(assert, computer.y + computer.height / 2, 360 + 190);
    page.tap('Digit2');
    page.draw();
    near(assert, score1.x + score1.width, 560);
    near(assert, score2.x, 720);
    const wide = score1.width;
    paddle1.score = 10;
    page.draw();
    assert.ok(score1.width > wide);
    near(assert, score1.x + score1.width, 560);
  },

  'served from the middle, to either side, within 30 degrees of level'() {
    const ways = new Set();
    for (let i = 0; i < 40; ++i) {
      const { ball } = game();
      near(assert, ball.x, 632);
      near(assert, ball.y, 352);
      near(assert, speedOf(ball), 540);
      assert.ok(Math.abs(ball.velocityY) <= 270 + 1e-6);
      ways.add(Math.sign(ball.velocityX));
    }
    assert.strictEqual(ways.size, 2);
  },

  'a wall and a paddle are heard, and the fourth hit is faster'() {
    const { page, ball, paddle1 } = game('Digit2');
    Object.assign(ball, { x: 600, y: 4, velocityX: 180, velocityY: -360 });
    page.frame(sixtieth);
    assert.strictEqual(ball.velocityY, 360);
    assert.deepStrictEqual(page.takeSounds(), ['wall']);
    for (let hit = 1; hit <= 5; ++hit) {
      Object.assign(ball, { x: 52, y: paddle1.y + 52, velocityX: -540, velocityY: 0 });
      page.frame(sixtieth);
      assert.strictEqual(ball.hits, hit);
      near(assert, ball.velocityX, hit === 4 ? 540 * 1.3 : 540);
      assert.deepStrictEqual(page.takeSounds(), ['paddle']);
    }
  },

  'past a paddle is a point to the other, and a new serve'() {
    const { page, ball, paddle1, paddle2 } = game('Digit2');
    Object.assign(ball, { x: 3, y: 100, velocityX: -540, velocityY: 0, hits: 5 });
    page.frame(sixtieth);
    assert.deepStrictEqual([paddle1.score, paddle2.score, ball.hits], [0, 1, 0]);
    near(assert, speedOf(ball), 540);
    Object.assign(ball, { x: 1261, y: 100, velocityX: 540, velocityY: 0 });
    page.frame(sixtieth);
    assert.deepStrictEqual([paddle1.score, paddle2.score], [1, 1]);
    assert.deepStrictEqual(page.takeSounds(), ['outleft', 'outright']);
  },

  'eleven ends the game, and Space starts another from the title'() {
    const { page, ball, paddle1, state, frames } = game('Digit2');
    paddle1.score = 10;
    paddle1.y = 5;
    Object.assign(ball, { x: 1261, y: 100, velocityX: 540, velocityY: 0 });
    page.frame(sixtieth);
    assert.strictEqual(state(), 'over');
    const { x } = ball;
    frames(10);
    assert.strictEqual(ball.x, x);
    page.tap('Space');
    assert.strictEqual(state(), 'title');
    assert.deepStrictEqual([paddle1.score, paddle1.y], [0, 300]);
  },

  'a pause stops play, and a key held or let go through it is known after'() {
    const { page, ball, paddle1, state, frames } = game('Digit2');
    ball.velocityX = ball.velocityY = 0;
    page.key('KeyS', true);
    frames(2);
    page.tap('Pause');
    assert.strictEqual(state(), 'paused');
    frames(10);
    near(assert, paddle1.y, 310);
    page.tap('Pause');
    assert.strictEqual(state(), 'playing');
    frames(1);
    near(assert, paddle1.y, 315);
    page.tap('Pause');
    page.key('KeyS', false);
    page.tap('Pause');
    frames(5);
    near(assert, paddle1.y, 315);
  },

  'the pads play too'() {
    const { page, ball, paddle1, paddle2, state, frames } = game('Digit2');
    ball.velocityX = ball.velocityY = 0;
    page.pad(0, [12]);
    page.pad(1, [], [0, 0.8]);
    frames(2);
    near(assert, paddle1.y, 290);
    near(assert, paddle2.y, 310);
    page.pad(0, []);
    page.pad(1, []);
    frames(2);
    near(assert, paddle1.y, 290);
    near(assert, paddle2.y, 310);
    page.pad(0, [9]);
    page.pad(0, [9]);
    assert.strictEqual(state(), 'paused');
  },

  'the second seat is a person\'s only when two play'() {
    const one = game('Digit1');
    Object.assign(one.ball, { x: 100, y: one.paddle2.y + 52, velocityX: 0, velocityY: 0 });
    one.page.key('ArrowUp', true);
    one.frames(10);
    assert.strictEqual(one.paddle2.y, 300);
    const two = game('Digit2');
    two.ball.velocityX = two.ball.velocityY = 0;
    two.page.key('ArrowUp', true);
    two.frames(10);
    near(assert, two.paddle2.y, 250);
  },

  'easy follows the ball; smart waits in the middle until it comes'() {
    const easy = game('Digit1');
    Object.assign(easy.ball, { x: 300, y: 50, velocityX: 0, velocityY: 0 });
    easy.frames(100);
    assert.ok(easy.paddle2.y < 50);
    const smart = game('KeyD', 'Digit1');
    Object.assign(smart.ball, { x: 300, y: 50, velocityX: -0.06, velocityY: 0 });
    smart.frames(100);
    assert.ok(Math.abs(smart.paddle2.y - 300) <= 8);
    Object.assign(smart.ball, { x: 800, y: 50, velocityX: 0.06 });
    smart.frames(100);
    assert.ok(smart.paddle2.y < 50);
  },

  'with nobody playing both paddles return the ball'() {
    const { paddle1, paddle2, ball, frames } = game('KeyD', 'Digit0');
    let mostHits = 0;
    for (let i = 0; i < 1800; ++i) {
      frames(1);
      mostHits = Math.max(mostHits, ball.hits);
    }
    assert.ok(mostHits >= 3);
    assert.ok(paddle1.y !== 300 && paddle2.y !== 300);
  },

  'how well the computer plays is kept, for the next game and the next visit'() {
    const storage = browserStorage();
    const page = open(file, storage);
    ['KeyD', 'Digit2'].forEach(key => page.tap(key));
    page.at('paddle1').score = 11;
    page.frame(sixtieth);
    page.tap('Space');
    assert.strictEqual(page.at('computer').look, 'smart');
    assert.strictEqual(open(file, storage).at('computer').look, 'smart');
  },

  'the title left alone plays the demo, always the same, until a key is pressed'() {
    const ends = [0, 1].map(() => {
      const { page, ball, paddle1, state, frames } = game('KeyD');
      frames(601);
      assert.ok(page.at('demoPlaying'));
      assert.strictEqual(state(), 'title');
      frames(200);
      assert.strictEqual(state(), 'playing');
      const end = [ball.x, ball.y, paddle1.y];
      page.tap('KeyX');
      assert.ok(!page.at('demoPlaying'));
      assert.strictEqual(state(), 'title');
      assert.strictEqual(page.at('computer').look, 'smart');
      return end;
    });
    assert.deepStrictEqual(ends[0], ends[1]);
    const { page, state, frames } = game();
    frames(600 + 1800 + 5);
    assert.ok(!page.at('demoPlaying'));
    assert.strictEqual(state(), 'title');
  },

  'long play keeps everything in the window'() {
    const { page, ball, paddle1, paddle2, state } = game('Digit1');
    let games = 0;
    for (let i = 0; i < 18000; ++i) {
      const key = Math.floor(i / 30) % 2 ? 'KeyW' : 'KeyS';
      if (i % 30 === 0) page.key(key, true);
      if (i % 30 === 20) page.key(key, false);
      if (state() === 'over') {
        ++games;
        page.tap('Space');
        page.tap('Digit1');
      }
      page.frame(sixtieth);
      // a paddle in a corner can send it at a wall it met in the same frame,
      // and the next: that far out at most
      const out = Math.max(-ball.x, ball.x - 1264, -ball.y, ball.y - 704);
      assert.ok(out <= 2 * speedOf(ball) * sixtieth);
      assert.ok(paddle1.score <= 11 && paddle2.score <= 11);
    }
    assert.ok(games > 0);
  },
};

for (const [what, check] of Object.entries(checks)) {
  check();
  console.log(`ok: ${what}`);
}

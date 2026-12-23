// snake.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What snake written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [head, body, food, walls, status, field] = ['head', 'body', 'food', 'walls', 'status', 'field'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const cell = thing => [thing.column, thing.row];
const cells = things => Array.from(things, cell);
const start = () => {
  page.tap('Digit1');
  frames(1);
};

// laid out by the rows, each in the middle of its cell
assert.strictEqual(walls.length, 104);
assert.deepStrictEqual(cell(head), [10, 12]);
assert.deepStrictEqual(cells(head.links), [[9, 12], [8, 12], [7, 12]]);
near(assert, head.x, 181);
near(assert, head.y, 261);
near(assert, food[0].x, 22 * 20 + 2);
page.draw();

// off by itself, eight cells a second, the body along its trail
start();
frames(7);
assert.deepStrictEqual(cell(head), [11, 12]);
frames(8);
assert.deepStrictEqual(cell(head), [12, 12]);
assert.deepStrictEqual(cells(head.links), [[11, 12], [10, 12], [9, 12]]);

// never straight back; a turn is taken at the next step
page.tap('KeyA');
assert.strictEqual(head.direction, 'right');
page.tap('ArrowUp');
frames(8);
assert.deepStrictEqual(cell(head), [12, 11]);
page.tap('KeyD');
frames(8);
page.tap('KeyS');
frames(7);
assert.deepStrictEqual(cell(head), [13, 12]);
page.tap('KeyD');

// paused, nothing goes on
page.tap('Pause');
const before = cell(head);
frames(60);
assert.strictEqual(state(), 'paused');
assert.deepStrictEqual(cell(head), before);
page.tap('Pause');

// the food: eaten, one longer and a little faster, and more of it elsewhere
page.takeSounds();
const eaten = food[0];
while (status.score === 0) frames(1);
assert.deepStrictEqual(cell(head), [23, 12]);
assert.strictEqual(body.length, 4);
assert.strictEqual(head.links.length, 4);
assert.strictEqual(status.speed, 8.25);
assert.deepStrictEqual(page.takeSounds(), ['eat']);
assert.strictEqual(food.length, 1);
assert.notStrictEqual(food[0], eaten);
assert.ok(![head, ...body, ...walls].some(thing => String(cell(thing)) === String(cell(food[0]))));

// the wall ends it, and Space starts all of it over
frames(120);
assert.strictEqual(state(), 'over');
assert.deepStrictEqual(cell(head), [31, 12]);
assert.deepStrictEqual(page.takeSounds().filter(sound => sound !== 'eat'), ['over']);
page.draw();
page.tap('Space');
assert.strictEqual(state(), 'title');
assert.deepStrictEqual(cell(head), [10, 12]);
assert.strictEqual(body.length, 3);
assert.strictEqual(status.speed, 8);

// into its own body: the last piece makes room, any other does not
start();
for (let more = 0; more < 2; ++more) {
  page.at('head.growing += 1');
  frames(8);
}
for (const key of ['KeyS', 'KeyA', 'KeyW']) {
  assert.strictEqual(state(), 'playing');
  page.tap(key);
  frames(8);
}
assert.strictEqual(state(), 'over');
page.tap('Space');

// a full field gets no more food
page.at("field.rows.forEach((row, down) => [...row].forEach((letter, across) => { if (!inCell(field, across + 1, down + 1)) putInCell(makeWall(), field, across + 1, down + 1); }))");
page.at('spawn(makeFood, field)');
assert.strictEqual(food.length, 1);
assert.strictEqual(field.things.flat().length, 32 * 22);
page.at('newGame()');
assert.strictEqual(walls.length, 104);

// left alone, the demo plays: the same game each time
const watched = () => {
  frames(600);
  assert.ok(page.at('demoPlaying'));
  frames(1790);
  const seen = [status.score, body.length, ...cell(head), ...cell(food[0])];
  frames(120);
  assert.ok(!page.at('demoPlaying'));
  assert.strictEqual(state(), 'title');
  return seen;
};
const first = watched();
assert.strictEqual(first[0], 120);
page.at('newGame()');
assert.deepStrictEqual(watched(), first);

// mossworm.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What mossworm written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [stones, line, heads, bodies, gardener, seeds, beetles, status] =
  ['stones', 'line', 'heads', 'bodies', 'gardener', 'seeds', 'beetles', 'status'].map(page.at);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const cell = thing => [thing.column, thing.row];
const step = 5; // frames, at twelve cells a second

// laid out by the rows: a worm of twelve, and the line over the patch unseen
assert.strictEqual(line.length, 30);
assert.ok(line.every(each => each.unseen));
assert.strictEqual(heads.length, 1);
assert.strictEqual(bodies.length, 11);
const [head] = heads;
assert.deepStrictEqual(cell(head), [13, 1]);
page.draw();

// off by itself, the body behind it
page.tap('Digit1');
frames(2 + step);
assert.deepStrictEqual(cell(head), [14, 1]);
assert.deepStrictEqual(Array.from(head.links, each => each.column), [13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3]);

// at the side it turns round, a row down
frames(17 * step);
assert.deepStrictEqual(cell(head), [30, 2]);
frames(step);
assert.deepStrictEqual(cell(head), [29, 2]);
assert.deepStrictEqual(cell(head.links[0]), [30, 2]);
assert.deepStrictEqual(cell(head.links[1]), [30, 1]);

// one of the worm hit is a stone, and the part behind has a head of its own
const justStepped = thing => {
  for (const { column, row } = thing; thing.column === column && thing.row === row;) frames(1);
};
const shoot = target => {
  page.at('seeds').length = 0;
  page.tap('Space');
  Object.assign(seeds[0], { x: target.x + target.width / 2 - 2, y: target.y + 16 });
  frames(2);
};
frames(13 * step);
const [hit, next, ...behind] = head.links.slice(4);
const before = stones.length;
assert.strictEqual(next.look, 'body');
shoot(hit);
assert.strictEqual(stones.length, before + 1);
assert.strictEqual(status.score, 10);
assert.strictEqual(seeds.length, 0);
assert.strictEqual(head.links.length, 4);
assert.strictEqual(next.look, 'falling');
assert.deepStrictEqual([...next.links], behind);
assert.strictEqual(next.direction, 'left');

// the stone in its way turns it
const { row } = next;
frames(2 * step);
assert.strictEqual(next.row, row + 1);
assert.strictEqual(next.direction, 'right');

// a head is worth a hundred
justStepped(head);
shoot(head);
assert.strictEqual(status.score, 110);
assert.strictEqual(heads.length, 0);

// a stone takes four seeds
const stone = stones.find(each => each.row === 27);
for (const look of ['worn', 'half', 'stub']) {
  shoot(stone);
  assert.strictEqual(stone.look, look);
}
near(assert, stone.x + stone.width / 2, (stone.column - 0.5) * 16);
shoot(stone);
assert.ok(!stones.includes(stone));
assert.strictEqual(status.score, 111);

// the gardener goes no higher than the line
gardener.x = 14;
page.key('KeyW', true);
frames(60);
near(assert, gardener.y, 40 + 26 * 16, 0.01);
page.key('KeyW', false);

// a beetle comes after nine seconds, and eats the stones it runs over
while (!beetles.length) frames(1);
const eaten = stones.find(each => each.row > 26);
Object.assign(beetles[0], { x: eaten.x - 17, y: eaten.y, velocityY: 0 });
frames(3);
assert.ok(!stones.includes(eaten));

// caught by the worm: it stands still while the gardener bursts, then starts again
const [caught] = next.links;
Object.assign(gardener, { x: caught.x, y: caught.y });
frames(step + 1);
assert.strictEqual(state(), 'caught');
assert.ok(!gardener.visible);
page.draw();
frames(90);
assert.strictEqual(state(), 'playing');
assert.strictEqual(status.lives, 2);
assert.ok(gardener.visible);
assert.strictEqual(beetles.length, 0);
assert.strictEqual(heads.length + bodies.length, 12);

// all shot, another worm comes
page.at('despawnAll(heads); despawnAll(bodies)');
frames(2);
assert.strictEqual(bodies.length, 11);

// out of lives
status.lives = 0;
frames(1);
assert.strictEqual(state(), 'over');
page.draw();

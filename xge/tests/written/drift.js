// drift.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What drift.xml written out as a page must do: the words of cometrun,
// arranged another way.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [flakes, gate, left, right, over, dart] = ['flakes', 'gate', 'left', 'right', 'over', 'dart'].map(page.at);
const plain = value => JSON.parse(JSON.stringify(value));
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const fly = (x, y, across, down) => Object.assign(dart, { x, y, velocityX: across, velocityY: down, struck: 0 });

// a picture is as big as its rows and its scale say, its own or its style's
assert.deepStrictEqual([gate.x, gate.y, gate.width, gate.height], [140, 90, 20, 20]);
assert.deepStrictEqual([left.width, left.height, dart.width, dart.height], [8, 6, 3, 1]);
assert.strictEqual(left.picture.colors['*'], 'orange');
assert.strictEqual(right.picture.colors['*'], 'cyan');
assert.deepStrictEqual([left.picture.flip, right.picture.flip, over.picture.flip], [undefined, 'horizontal', 'vertical']);
page.draw();

// each row at its own speed, the fifth by its number
const speeds = [0, 3, 6, 9, 12].map(index => flakes[index].velocityX);
assert.deepStrictEqual(speeds, [60, -30, 60, -30, 0]);
assert.deepStrictEqual([flakes[4].x, flakes[4].y], [96, 20]);

// round at every side, only once wholly out, and the spacing kept
fly(20, 60, 0, 0);
flakes[0].x = 297;
frames(1);
near(assert, flakes[0].x, 298);
frames(3);
near(assert, flakes[0].x, -5, 1.01);
flakes[12].y = 197;
frames(12);
near(assert, flakes[12].y, -5, 1);

// started again by its key: where they were, how they went
page.tap('KeyR');
assert.deepStrictEqual([flakes[0].x, flakes[4].x, flakes[4].y, flakes[4].velocityX], [10, 96, 20, -30]);

// against the side of the ring, however fast; inside it nothing is touched
fly(5, 99, 60000, 0);
frames(1);
near(assert, dart.x, 137);
assert.strictEqual(dart.struck, 1);
fly(150, 99, 60, 0);
frames(1);
assert.strictEqual(dart.struck, 0);
frames(20);
near(assert, dart.x, 153);
assert.strictEqual(dart.struck, 1);

// a smaller look of it, no longer in the way there
page.tap('KeyO');
assert.deepStrictEqual([gate.width, gate.height, gate.looks.open.picture.colors.g], [5, 5, 'red']);
fly(150, 99, 60, 0);
frames(20);
assert.strictEqual(dart.struck, 0);

// a hook is met where it is drawn: in the open corner of it, not at all, and
// each turned its own way round
page.key('KeyO', true);
fly(23, 151, 60, 0);
frames(1);
assert.deepStrictEqual([dart.struck, left.hits], [0, 0]);
fly(61, 151, 60, 0);
frames(1);
assert.deepStrictEqual([dart.struck, right.hits], [0, 0]);
fly(66, 146, 0, 600);
frames(1);
assert.deepStrictEqual([dart.struck, right.hits, left.hits], [1, 1, 0]);
assert.deepStrictEqual(plain(page.takeSounds()), ['knock']);

// a member that leaves goes back to its own place, its number kept
right.velocityX = 60000;
frames(1);
assert.deepStrictEqual([right.x, right.y, right.velocityX, right.hits], [60, 150, 0, 1]);
page.draw();

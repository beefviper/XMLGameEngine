// coralkeep.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Coral Keep written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [raiders, lane1, lane2, lane3, lane4, posts, harpoons, bolts, booms, ruins, keep, status, label, message] =
  ['raiders', 'lane1', 'lane2', 'lane3', 'lane4', '[leftpost, middlepost, rightpost]',
    '[leftharpoons, middleharpoons, rightharpoons]', 'bolts', 'booms', 'ruins', 'theKeep', 'status', 'label', 'message'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const swimming = lane => [...lane].filter(raider => raider.visible);
const wave = () => page.at('wave.name');
page.draw();

// nobody swims until the wave sends one, three seconds in
page.tap('Digit1');
pass(2.9);
assert.strictEqual(raiders.length, 12);
assert.strictEqual(swimming(raiders).length, 0);
pass(0.2);
assert.strictEqual(swimming(raiders).length, 1);
assert.strictEqual(swimming(lane1).length, 1);
near(assert, lane1[0].velocityX, 120);

// at the right side it goes down a lane, from the left again
lane1[0].x = 603;
pass(0.05);
assert.strictEqual(swimming(lane1).length, 0);
assert.strictEqual(swimming(lane2).length, 1);
assert.ok(lane2[0].x < 0);
near(assert, lane2[0].y, 105);

// in the lowest it goes round, and there it shoots down
page.at('reveal(lane4)');
lane4[0].x = 639;
pass(0.05);
assert.strictEqual(swimming(lane4).length, 1);
assert.ok(lane4[0].x < 0);
lane4[0].x = 100;
page.takeSounds();
for (let waited = 0; waited < 4.1 && bolts.length === 0; waited += 0.1) pass(0.1);
assert.strictEqual(bolts.length, 1);
assert.ok(page.takeSounds().includes('bolt'));
near(assert, bolts[0].velocityY, 300);

// each post shoots the way it is turned, two at most
for (const [index, key] of ['KeyA', 'KeyW', 'KeyD'].entries()) {
  for (let i = 0; i < 3; ++i) page.tap(key);
  assert.strictEqual(harpoons[index].length, 2);
}
const going = harpoons.map(([one]) => [one.velocityX, one.velocityY].map(Math.round));
assert.strictEqual(JSON.stringify(going), JSON.stringify([[297, -297], [0, -420], [-297, -297]]));
near(assert, posts[0].width, 28);
near(assert, harpoons[1][0].y + 2, posts[1].y);

// a raider hit is out of play, and leaves bubbles that are gone when shown through
for (const raider of raiders) raider.visible = false;
page.at('reveal(lane3)');
lane3[0].x = 200;
Object.assign(harpoons[1][0], { x: lane3[0].x + 10, y: lane3[0].y + 16 });
page.frame(1 / 60);
assert.deepStrictEqual([lane3[0].visible, harpoons[1].length, status.score, booms.length], [false, 1, 100, 1]);
const picture = () => page.at('Object.keys(pictures).find(name => pictures[name] === pictureOf(booms[0]))');
assert.strictEqual(picture(), 'bubblesA');
pass(0.1);
assert.strictEqual(picture(), 'bubblesB');
pass(0.2);
assert.strictEqual(booms.length, 0);

// a building hit falls, its cloud's last picture staying longest
bolts.length = 0;
page.at('makeBolt()');
Object.assign(bolts[0], { x: keep[0].x + 10, y: keep[0].y - 17 });
page.frame(1 / 60);
assert.deepStrictEqual([keep[0].visible, bolts.length, ruins.length], [false, 0, 1]);
pass(0.75);
assert.strictEqual(ruins.length, 1);
pass(0.2);
assert.strictEqual(ruins.length, 0);

// enough down: the next wave, faster and with a look of its own
page.at('tally.downed = 12');
page.frame(1 / 60);
assert.deepStrictEqual([wave(), label.look, page.at('tally.downed'), swimming(raiders).length], ['wave2', 'wave2', 0, 0]);
assert.ok([...raiders].every(raider => raider.look === 'wave2'));
page.at('tally.downed = 16');
page.frame(1 / 60);

// the third sends two at once, and its end is the game's
pass(2.25);
assert.deepStrictEqual([swimming(lane1).length, swimming(lane3).length], [1, 1]);
near(assert, lane1[0].velocityX, 210);
page.at('tally.downed = 20');
page.frame(1 / 60);
assert.ok(page.at('current() === states.over'));
assert.strictEqual(message.look, 'won');
page.draw();

// over again, all as it was; the keep gone loses
page.tap('Space');
page.tap('Digit1');
assert.deepStrictEqual([wave(), label.look, status.score, keep[0].visible], ['wave1', 'wave1', 0, true]);
for (const building of keep) building.visible = false;
page.frame(1 / 60);
assert.strictEqual(message.look, 'lost');

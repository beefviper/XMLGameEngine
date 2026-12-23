// nightwings.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Night Wings written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const [player, moths, beams, spores, mothlings, booms, wrecks] =
  ['player', 'moths', 'beams', 'spores', 'mothlings', 'booms', 'wrecks'].map(page.at);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const flying = () => [...moths].filter(moth => moth.visible);
const wave = () => page.at('Object.keys(waves).find(name => waves[name] === wave)');
const quiet = () => { for (const moth of moths) moth.timers = []; };
// a beam right under a thing, that has it a few frames later
const shine = thing => {
  page.at('despawnAll(beams)');
  const beam = page.at('makeBeam()');
  player.x = thing.x + thing.width / 2 - 19.5;
  beam.y = thing.y + thing.height + 1;
  for (let i = 0; i < 5 && beams.includes(beam); ++i) page.frame(1 / 60);
};

// the first wave: six flutter from side to side at their own speeds
page.draw();
page.tap('Digit1');
assert.deepStrictEqual([wave(), flying().length, player.lives], ['wave1', 6, 3]);
assert.deepStrictEqual(flying().map(moth => moth.velocityX), [120, -150, 90, -120, 150, -90]);
quiet();
flying()[0].x = 600;
pass(0.5);
assert.strictEqual(flying()[0].velocityX, -120);

// the lantern rolls and stops at the side, and its beam goes with it
page.key('KeyA', true);
pass(3);
assert.strictEqual(player.x, 0);
page.key('KeyA', false);
player.x = 580;
page.tap('Space');
page.tap('Space');
assert.strictEqual(beams.length, 1);
page.key('ArrowRight', true);
pass(0.1);
assert.ok(player.x > 580);
assert.strictEqual(beams[0].x, player.x + 18);
page.key('ArrowRight', false);

// one lit is thirty, and the last one brings the next wave and a life
shine(flying()[0]);
assert.deepStrictEqual([player.score, flying().length, booms.length], [30, 5, 1]);
while (wave() === 'wave1') shine(flying()[0]);
assert.deepStrictEqual([player.score, wave(), player.lives, flying().length], [180, 'wave2', 4, 4]);
near(assert, flying()[0].velocityX, 150);

// one of these breaks into two that dive, also the last one
quiet();
shine(flying()[0]);
assert.deepStrictEqual([player.score, flying().length, mothlings.length], [230, 3, 2]);
shine(mothlings[0]);
assert.deepStrictEqual([player.score, mothlings.length], [255, 1]);
page.at('despawnAll(mothlings)');
while (flying().length) {
  page.at('despawnAll(mothlings)');
  shine(flying()[0]);
}
assert.deepStrictEqual([wave(), mothlings.length], ['wave2', 2]);
page.at('despawnAll(mothlings)');
page.frame(1 / 60);
assert.deepStrictEqual([wave(), flying().length, player.lives], ['wave3', 3, 5]);

// the big ones are singed first
quiet();
const [big] = flying();
player.score = 0;
shine(big);
assert.deepStrictEqual([big.look, big.visible, player.score], ['singed', true, 20]);
shine(big);
assert.deepStrictEqual([big.visible, player.score], [false, 120]);

// a spore puts the lantern out for a while: no beam comes from it
const falls = () => {
  const spore = page.at('makeSpore()');
  Object.assign(spore, { x: player.x + 18, y: player.y - 10 });
  pass(0.1);
};
page.at('despawnAll(beams)');
falls();
assert.deepStrictEqual([player.visible, wrecks.length, spores.length, player.lives], [false, 1, 0, 5]);
page.tap('Space');
assert.strictEqual(beams.length, 0);
pass(1.3);
assert.deepStrictEqual([player.visible, player.x, player.lives], [true, 300.5, 4]);

// one past the hitbox of the lantern does not touch it
Object.assign(page.at('makeSpore()'), { x: player.x - 2, y: player.y - 10 });
pass(0.3);
assert.strictEqual(player.visible, true);

// paused, nothing goes on
page.tap('Pause');
const before = flying()[0].x;
pass(0.5);
page.draw();
assert.strictEqual(flying()[0].x, before);
page.tap('Pause');

// the last life ends the game, the last moth wins it
player.lives = 1;
falls();
pass(1.3);
assert.strictEqual(page.at('message.look'), 'lost');
page.draw();
page.tap('Space');
assert.deepStrictEqual([wave(), player.lives, player.score], ['wave1', 3, 0]);
page.tap('Digit1');
page.at("enterWave('wave3')");
for (const moth of flying()) moth.visible = false;
page.frame(1 / 60);
assert.strictEqual(page.at('message.look'), 'won');
assert.strictEqual(page.at('current() === states.over'), true);

// left alone, the title plays the demo
page.tap('Space');
pass(20);
assert.strictEqual(page.at('demoPlaying'), true);
assert.ok(player.score > 0);
page.draw();

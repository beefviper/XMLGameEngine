// shortorder.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What Short Order written out as a page must do.

'use strict';

const assert = require('assert');
const { open, near } = require('./page.js');

const page = open(process.argv[2]);
const pass = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const [status, cook, mice, slices, top1, plates, flours] =
  ['status', 'cook', 'mice', 'slices', 'top1', 'plates', 'flours'].map(page.at);
const isPlayed = state => page.at(`current() === states.${state}`);
const put = (thing, x, y) => Object.assign(thing, { x, y, velocityX: 0, velocityY: 0, walk: undefined });
const looks = layer => new Set(layer.map(slice => slice.look));
page.draw();
page.tap('Digit1');
page.draw();
const [mouse, other] = mice;
const hold = () => mice.forEach(one => { one.timers.forEach(timer => { timer.left = Infinity; }); put(one, 0, 32); });
pass(0.1);
hold();
const onto = ({ x, y }) => [x, y - 24];

// the length of a layer walked: pressed piece by piece, and the last drops it all
put(cook, ...onto(top1[0]));
page.key('KeyD', true);
pass(0.5);
assert.strictEqual(top1[0].look, 'pressed');
assert.strictEqual(top1[3].look, 'up');
const { y } = top1[0];
const from = status.score;
while (top1[3].look === 'up') page.frame(1 / 60);
page.key('KeyD', false);
assert.deepStrictEqual([[...looks(top1)], status.score], [['tipping'], from + 100]);
pass(0.2);
assert.ok(top1.every(slice => slice.look === 'falling' && slice.leap && slice.y > y));
page.draw();

// landed two tiles down it knocks the layer there on in its turn
const under = slices.filter(slice => !top1.includes(slice) && slice.x === top1[0].x).sort((one, two) => one.y - two.y)[0];
put(top1[0], top1[0].x, under.y - 64);
top1.forEach(slice => { slice.y = under.y - 64; slice.leap = undefined; });
page.at('become')(top1[0], 'up');
top1.forEach(slice => page.at('become')(slice, 'tipping'));
pass(0.5);
assert.deepStrictEqual([...looks(under.mates())], ['falling']);
pass(0.6);
near(assert, top1[0].y, y + 64 * Math.round((top1[0].y - y) / 64), 0.01);
assert.strictEqual(top1[0].look, 'up');

// a mouse on a layer that tips rides it down, and the layer goes a shelf further
const layer = top1;
put(cook, 480, 384);
const high = layer[0].y;
layer.forEach(slice => page.at('become')(slice, 'up'));
put(mouse, ...onto(layer[1]));
const ridden = status.score;
page.at('sliceKnocked')(layer[0]);
pass(0.1);
assert.deepStrictEqual([mouse.look, mouse.touchable, layer[0].riders], ['riding', false, 1]);
pass(0.6);
assert.ok(status.score >= ridden + 100 + 1000);
assert.strictEqual(mouse.look, 'away');
page.draw();
pass(0.8);
assert.ok(layer[0].y > high + 64);
pass(4);
assert.deepStrictEqual([mouse.look, mouse.touchable], ['run', true]);

// one under where it lands is squashed
hold();
const meat = page.at('meat1');
page.at('startSlices')();
put(other, meat[1].x, meat[1].y + 64 - 20);
const squashed = status.score;
page.at('sliceKnocked')(meat[0]);
pass(0.45);
assert.ok(status.score >= squashed + 500);
assert.strictEqual(other.look, 'away');

// off the lowest shelf a layer falls and lies on its plate
const last = page.at('bottom1');
page.at('sliceKnocked')(last[0]);
pass(4);
assert.deepStrictEqual([...looks(last)], ['served']);
assert.strictEqual(last[0].y, plates[0].y - 8);

// flour dazes a mouse; it costs one of the pinches
hold();
page.at('become')(mouse, 'run');
put(cook, 200, 384);
put(mouse, 232, 384);
const { flour } = status;
page.tap('KeyE');
page.tap('KeyE');
assert.deepStrictEqual([flours.length, status.flour], [1, flour - 1]);
pass(0.05);
assert.strictEqual(mouse.look, 'dazed');
pass(3.2);
assert.strictEqual(mouse.look, 'run');

// it catches the cook, who starts again with a life less
put(mouse, cook.x + 10, cook.y);
pass(0.1);
assert.ok(isPlayed('caught'));
page.draw();
pass(2);
assert.deepStrictEqual([isPlayed('playing'), status.lives], [true, 2]);

// all of it served: the next order, every layer back on its shelf
slices.forEach(slice => page.at('become')(slice, 'served'));
pass(0.1);
assert.ok(isPlayed('served'));
pass(2.1);
assert.deepStrictEqual([isPlayed('playing'), status.order, [...looks(top1)], top1[0].y], [true, 2, ['up'], y]);

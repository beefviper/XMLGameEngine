// gin.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What gin.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [cards, stock, discard, mine, northcards, table] = ['cards', 'stock', 'discard', 'mine', 'northcards', 'table'].map(page.at);
const [you, north] = [...page.at('players')];
const lay = page.at('lay');
const frames = seconds => { for (let i = 0; i < seconds * 60; ++i) page.frame(1 / 60); };
const press = key => { page.tap(key); page.frame(1 / 60); };
const card = name => cards.find(({ rank, suit }) => `${rank}.${suit}` === name);
const names = ({ has }) => has.map(({ rank, suit }) => `${rank}.${suit}`).join(' ');
const pointAt = (pile, name) => { Object.assign(you, { on: pile, at: name ? pile.has.indexOf(card(name)) : pile.has.length - 1 }); page.frame(1 / 60); };
const draw = pile => { pointAt(pile); press('Space'); };
const letGo = (name, key = 'Space') => { pointAt(mine, name); press(key); page.frame(1 / 60); };
// These hands and this discard, the rest in the stock: your turn, to draw.
const set = (yours, norths, up) => {
  if (page.at('current() === states.over')) press('Space');
  page.at('gather')(cards, stock);
  for (const [hand, pile] of [[yours, mine], [norths, northcards], [up, discard]]) {
    const dealt = hand.split(' ').map(card);
    stock.has.splice(0, 52, ...stock.has.filter(each => !dealt.includes(each)));
    lay(dealt, pile);
  }
  assert.strictEqual(new Set([mine, northcards, discard, stock].flatMap(({ has }) => has)).size, 52);
  assert.strictEqual(stock.has.length, 52 - mine.has.length - northcards.has.length - discard.has.length);
  Object.assign(table, { look: 'drawing', knocking: 0 });
  Object.assign(you, { score: 0 });
  Object.assign(north, { score: 0, discarded: 0 });
  page.at('giveTurn')(you);
  page.frame(1 / 60);
};
const nine = '3.2 4.2 5.2 7.1 7.2 7.4 9.3 10.3 11.3';
const high = '1.1 3.1 5.1 9.4 11.4 13.3 2.4 4.3 6.3 8.2';

// The deal: ten each, yours face up, and one turned up.
press('Digit1');
frames(0.5);
assert.deepStrictEqual([mine, northcards, discard, stock].map(({ has }) => has.length), [10, 10, 1, 31]);
assert.ok(mine.has.every(({ look }) => look === 'face') && northcards.has.every(({ look }) => look === 'back'));
assert.deepStrictEqual([you.turn, you.look, north.look], [1, 'draw', 'waiting']);

// Laid out in melds that leave the least; court cards count ten, the ace one.
set('5.2 6.2 7.2 7.1 7.4 11.1 12.1 13.1 1.4 2.1', high, '10.2');
assert.strictEqual(mine.deadwood, 14);
assert.strictEqual(northcards.deadwood, 58);
assert.deepStrictEqual(names(mine).split(' ').slice(6), ['2.1', '5.2', '6.2', '1.4']);
// the ace is below the two, not above the king, and a run is of one suit
set('12.1 13.1 1.1 4.2 5.2 6.4 9.2 10.3 2.3 8.1', high.replace('1.1 ', ''), '10.2');
assert.strictEqual(mine.deadwood, 65);

// A card of your own does nothing before you draw; then the best ten count.
set(`${nine} 13.4`, high, '2.1');
letGo('13.4');
assert.deepStrictEqual([mine.has.length, you.look], [10, 'draw']);
draw(discard);
assert.deepStrictEqual([mine.has.length, mine.deadwood, you.look, table.look], [11, 2, 'discard', 'discarding']);
assert.strictEqual(north.look, 'waiting');
letGo('13.4');
assert.strictEqual(names(discard), '13.4');
assert.deepStrictEqual([north.turn, north.look], [1, 'draw']);

// North takes a discard that melds and lets go of what leaves the least.
set(`${nine} 6.4`, '4.4 5.4 1.1 3.1 9.1 11.1 13.3 2.3 4.3 8.2', '12.2');
draw(discard);
letGo('6.4');
frames(3);
assert.ok(northcards.has.includes(card('6.4')));
assert.deepStrictEqual([northcards.has.length, northcards.deadwood, names(discard)], [10, 37, '11.1']);
assert.deepStrictEqual([you.turn, you.look], [1, 'draw']);
// else it draws from the stock
set(`${nine} 13.4`, '1.1 2.2 3.3 1.4 2.4 3.4 4.1 5.3 6.3 7.3', '2.1');
draw(discard);
letGo('13.4');
frames(1.2);
assert.strictEqual(names(discard), '13.4');
assert.deepStrictEqual([northcards.has.length, stock.has.length], [11, 30]);

// A knock at ten or less: the difference, once north has laid off onto your melds.
set(`${nine} 13.4`, high, '2.1');
draw(discard);
letGo('13.4', 'KeyK');
assert.deepStrictEqual([you.score, table.look, page.at('message').look], [56, 'done', 'youknock']);
assert.ok(northcards.has.every(({ look }) => look === 'face'));
set(`${nine} 13.4`, '6.2 7.3 12.3 13.3 1.1 3.1 5.1 9.4 2.4 4.3', '2.1');
draw(discard);
letGo('13.4', 'KeyK');
assert.deepStrictEqual([page.at('laidOff')(northcards, mine), you.score], [24, 22]);

// Gin, with nothing laid off; an undercut; and too much to knock.
set(`${nine} 12.3`, high, '6.1');
draw(discard);
letGo('6.1', 'KeyK');
assert.deepStrictEqual([you.score, page.at('message').look], [83, 'yougin']);
set(`${nine} 13.4`, '1.1 1.2 1.3 2.1 2.2 2.4 3.1 3.3 3.4 4.4', '9.1');
draw(discard);
letGo('13.4', 'KeyK');
assert.deepStrictEqual([you.score, north.score, page.at('message').look], [0, 30, 'youcut']);
set('1.1 3.2 5.3 7.4 9.1 11.2 13.3 2.3 4.1 6.2', high.replace('1.1', '1.2').replace('13.3', '13.1'), '8.3');
draw(discard);
letGo('13.3', 'KeyK');
assert.deepStrictEqual([table.look, north.turn, you.score], ['drawing', 1, 0]);

// North knocks as soon as it can.
set('1.1 3.1 5.1 9.4 11.4 13.3 2.4 4.3 6.3 8.2', `${nine} 13.4`, '2.1');
draw(discard);
letGo('13.3');
frames(3.2);
assert.strictEqual(table.look, 'done');
assert.ok(north.score > 0);

// Two cards left in the stock: no score. Then the next hand.
set(`${nine} 13.4`, high, '2.1');
stock.has.length = 2;
page.frame(1 / 60);
assert.deepStrictEqual([table.look, page.at('message').look, you.score + north.score], ['done', 'void', 0]);
press('Space');
frames(0.5);
assert.deepStrictEqual([table.look, mine.has.length, stock.has.length], ['drawing', 10, 31]);

// The mouse draws and discards too.
set(`${nine} 13.4`, high, '2.1');
page.point(discard.x + 20, discard.y + 30);
page.click(0);
frames(0.05);
assert.strictEqual(mine.has.length, 11);
const { x, y } = card('13.4');
page.point(x + 10, y + 60);
page.click(0);
page.frame(1 / 60);
assert.strictEqual(names(discard), '13.4');

// At 100 after a hand the higher score wins.
set(`${nine} 13.4`, high, '2.1');
you.score = 60;
draw(discard);
letGo('13.4', 'KeyK');
page.frame(1 / 60);
assert.ok(page.at('current() === states.over'));
assert.strictEqual(page.at('winner').look, 'you');
press('Space');

// With nobody playing the computer plays your cards.
press('Digit0');
frames(20);
assert.ok(discard.has.length > 4 || you.score + north.score > 0 || table.first);

// a hand grown far too large is still laid out at once
{
  const page = open(process.argv[2]);
  page.draw();
  page.tap('Digit1');
  const began = Date.now();
  for (const many of [14, 16, 30]) page.at(`sortMelds({ has: cards.slice(0, ${many}), counts: 10 })`);
  assert.ok(Date.now() - began < 5000);
}

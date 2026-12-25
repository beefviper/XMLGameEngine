// backgammon.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// What backgammon.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [cursor, table, redside, whiteside, cube] = ['cursor', 'table', 'redside', 'whiteside', 'cube'].map(page.at);
const frames = many => { for (let i = 0; i < many; ++i) page.frame(1 / 60); };
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });

// how many a side has at each place of its own way: 0 the bar, 24 the last point, 25 off
const pieces = side => page.at(`Object.fromEntries(boardNow().${side}.map((many, place) => [place, many]).filter(([, many]) => many))`);
const same = (side, places) => assert.deepStrictEqual({ ...pieces(side) }, places);
const lay = (turn, red, white) => page.at(`{
  theBoard.things.forEach(pieces => pieces.length = 0);
  for (const [make, side, places] of [[makeTheRed, 'red', ${JSON.stringify(red)}], [makeTheWhite, 'white', ${JSON.stringify(white)}]]) {
    for (const [place, many] of Object.entries(places)) for (let i = 0; i < many; ++i) putOnBoard(make(), theBoard, routes[side][place]);
  }
  letGo(cursor);
  become(cursor, 'free');
  giveTurn(${turn});
  countPips();
}`);
// two dice on the table, as if they fell so
const thrown = (one, two) => page.at(`{
  gather(dice, used);
  send(used, rolled, 2);
  [dice[2].worth, dice[3].worth] = [${one}, ${two}];
  become(table, 'moving');
}`);
const pressAt = (side, place) => {
  page.at(`putInCell(cursor, pointer, routes.${side}[${place}] % 14 + 1, Math.floor(routes.${side}[${place}] / 14) + 1)`);
  press('Space');
};
const move = (side, from, to) => { pressAt(side, from); pressAt(side, to); };

page.draw();
assert.strictEqual(state(), 'title');
press('Digit2');
assert.deepStrictEqual([state(), table.look, redside.turn, redside.pips, whiteside.pips], ['playing', 'rolling', 1, 167, 167]);
same('red', { 1: 2, 12: 5, 17: 3, 19: 5 });
same('white', { 1: 2, 12: 5, 17: 3, 19: 5 });
page.draw();

// a roll: two dice, or four alike
press('Space');
const rolled = page.at('rolled.has.map(({ worth }) => worth)');
assert.ok(rolled.every(worth => worth >= 1 && worth <= 6));
assert.strictEqual(rolled.length, rolled[0] === rolled[1] ? 4 : 2);
page.at('Math.random = () => 0.5');
page.at("become(table, 'rolling')");
press('Space');
assert.strictEqual(page.at('rolled.has.map(({ worth }) => worth).join()'), '4,4,4,4');

// red's two on the ace point: the keys take the frame there, and the marks say where; its pips are counted as the turn goes
thrown(3, 1);
page.frame(1 / 60);
assert.deepStrictEqual([cursor.column, cursor.row], [13, 2]);
press('Space');
assert.deepStrictEqual([cursor.look, page.at('heldmark.length'), page.at('movemark.length')], ['held', 1, 2]);
page.draw();
press('ArrowLeft', 'Space'); // the one
assert.deepStrictEqual([cursor.look, page.at('rolled.has.length'), redside.pips], ['free', 1, 167]);
same('red', { 1: 1, 2: 1, 12: 5, 17: 3, 19: 5 });
move('red', 12, 14); // there is no two
same('red', { 1: 1, 2: 1, 12: 5, 17: 3, 19: 5 });
press('KeyX');
move('red', 12, 15);
assert.deepStrictEqual([whiteside.turn, table.look, redside.pips], [1, 'rolling', 163]);

// one that stands alone is hit, and waits on the bar until it comes in
lay('redside', { 1: 1, 19: 2 }, { 20: 1, 24: 1 });
assert.strictEqual(page.at('facing.red[5]'), 20);
thrown(4, 2);
move('red', 1, 5);
same('white', { 0: 1, 24: 1 });
move('red', 5, 7);
thrown(3, 5);
move('white', 24, 25); // not while one waits
same('white', { 0: 1, 24: 1 });
press('KeyX');
move('white', 0, 3);
same('white', { 3: 1, 24: 1 });

// with every way in closed there is no move
lay('redside', { 0: 1, 19: 2 }, { 19: 2, 20: 2, 21: 2, 22: 2, 23: 2, 24: 2 });
thrown(6, 3);
frames(2);
assert.strictEqual(table.look, 'stuck');
press('Space');
frames(1);
assert.deepStrictEqual([whiteside.turn, table.look], [1, 'rolling']);

// both dice are played when both can be, and else the bigger
lay('redside', { 1: 1 }, { 17: 2, 21: 2 });
thrown(3, 5);
assert.strictEqual(page.at('movesOnTurn().map(({ die }) => die).join()'), '5');
lay('redside', { 1: 1 }, { 16: 2, 20: 2 });
page.at("gather(dice, used); send(used, rolled, 2); [dice[2].worth, dice[3].worth] = [6, 2]");
assert.strictEqual(page.at('mostPlayed(boardNow(), "red", [2, 6])'), 1);
assert.strictEqual(page.at('movesOnTurn().map(({ die }) => die).join()'), '6');

// off the board only once all are home, and past the end only the one furthest back
lay('redside', { 18: 1, 19: 1 }, { 1: 2 });
thrown(6, 1);
move('red', 19, 25);
same('red', { 18: 1, 19: 1 });
press('KeyX');
move('red', 18, 19);
move('red', 19, 25);
same('red', { 19: 1, 25: 1 });
lay('redside', { 21: 1, 23: 1, 25: 13 }, { 1: 2, 25: 13 });
thrown(6, 5);
move('red', 23, 25);
same('red', { 21: 1, 23: 1, 25: 13 });
press('KeyX');
move('red', 21, 25);
move('red', 23, 25);
frames(2);
assert.deepStrictEqual([state(), page.at('match.winner'), page.at('match.won')], ['over', 0, 1]);
page.draw();

// c offers to double: taken, the cube is the other side's
press('Space');
assert.strictEqual(state(), 'title');
press('Digit2', 'KeyC');
frames(1);
assert.strictEqual(state(), 'offered');
page.draw();
press('KeyY');
assert.deepStrictEqual([state(), cube.value, cube.owner], ['playing', 2, 2]);
press('KeyC');
frames(1);
assert.strictEqual(state(), 'playing');
page.at('pass(onTurn())');
frames(1);
press('KeyC');
frames(1);
press('KeyN');
assert.deepStrictEqual([state(), page.at('match.winner'), page.at('match.won')], ['over', 1, 2]);

// the computer takes a double when the race is even, and offers one when well ahead
press('Space', 'Digit1', 'KeyC');
frames(4);
assert.deepStrictEqual([state(), cube.value, cube.owner], ['playing', 2, 2]);
page.at('cube.value = 1; cube.owner = 0');
lay('whiteside', { 0: 1, 19: 6 }, { 19: 2, 20: 2, 21: 2, 22: 2, 23: 2, 24: 2 });
page.at("become(table, 'rolling')");
frames(4);
assert.strictEqual(state(), 'offered');
frames(30);
press('KeyY');
assert.deepStrictEqual([state(), cube.value, cube.owner], ['playing', 2, 1]);
frames(10);
assert.strictEqual(state(), 'playing');

// and it hits one that stands alone when it can
lay('whiteside', { 5: 1, 19: 2 }, { 12: 2, 17: 1, 19: 3 });
page.at('cube.owner = 1');
thrown(3, 1);
frames(300);
assert.strictEqual(pieces('red')[0], 1);

// left to itself it plays a game to its end
press('Pause');
page.draw();
assert.strictEqual(state(), 'paused');
press('Pause');
page.at('{ let last = 3; Math.random = () => (last = last * 16807 % 2147483647) / 2147483647; }');
page.at('newGame()');
press('Digit0');
for (let i = 0; i < 60000 && state() !== 'over'; ++i) page.frame(1 / 60);
assert.strictEqual(state(), 'over');
page.draw();

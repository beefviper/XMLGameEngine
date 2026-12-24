// tictactoe.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What tictactoe.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [match, cursor, crosses, noughts, winner] = ['match', 'theCursor', 'crosses', 'noughts', 'winner'].map(page.at);
const frames = count => { for (let i = 0; i < count; ++i) page.frame(1 / 60); };
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
const board = () => page.at('Array.from(cells, cell => (boardNow()[cell] ?? ".")).join("")');
// a click in the middle of a square, counted from 0
const mark = cell => {
  page.point(1, 1);
  page.point(220 + 120 * (cell % 3 + 0.5), 110 + 120 * (Math.floor(cell / 3) + 0.5));
  page.click(0);
  page.frame(1 / 60);
};
// until the computer has answered
const answered = () => { for (let i = 0; i < 300 && state() === 'playing' && noughts.turn; ++i) page.frame(1 / 60); };
page.draw();

// two players in turn: a taken square is refused, and stays its owner's
press('Digit2');
assert.strictEqual(state(), 'playing');
press('Space', 'Space');
assert.deepStrictEqual([board(), match.made, noughts.turn], ['....x....', 1, 1]);
press('KeyW', 'KeyA', 'KeyA', 'Space');
assert.deepStrictEqual([board(), cursor.column, cursor.row], ['o...x....', 1, 1]);
assert.deepStrictEqual([crosses.look, noughts.look], ['moving', 'waiting']);
page.draw();

// three on a slant win
mark(2);
mark(1);
assert.strictEqual(state(), 'playing');
mark(6);
assert.deepStrictEqual([state(), winner.look], ['over', 'x']);
page.draw();
press('Space');
assert.deepStrictEqual([state(), board(), crosses.turn, noughts.turn], ['title', '.........', 1, 0]);

// a full grid with no line is a draw
press('Digit2');
[0, 1, 2, 4, 3, 5, 7, 6, 8].forEach(mark);
assert.deepStrictEqual([state(), winner.look], ['over', 'draw']);
press('Space');

// against the computer: it takes a moment, walks there and presses; a person's keys do
// nothing meanwhile
press('Digit1');
mark(4);
press('KeyW', 'Space');
mark(8);
assert.deepStrictEqual([board(), match.made], ['....x....', 1]);
frames(30);
assert.strictEqual(match.made, 1);
answered();
assert.strictEqual(match.made, 2);
assert.match(board(), /^(o........|..o......|......o..|........o)$/); // the middle taken, only a corner holds
answered();

// it plays to the end of the game: whatever a person does, it never loses
const outcomes = new Set();
for (let game = 0; game < 25; ++game) {
  while (state() !== 'title') state() === 'playing' ? (mark(Math.floor(Math.random() * 9)), answered()) : press('Space');
  press('Digit1');
  while (state() === 'playing') {
    mark(Math.floor(Math.random() * 9));
    answered();
  }
  outcomes.add(winner.look);
}
assert.ok(outcomes.has('o') && !outcomes.has('x'), [...outcomes].join());

// watched, smart against smart comes to a draw; paused, nothing goes on
press('Space', 'Digit0');
frames(60);
press('Pause');
const made = match.made;
frames(400);
assert.strictEqual(match.made, made);
press('Pause');
for (let i = 0; i < 3000 && state() === 'playing'; ++i) page.frame(1 / 60);
assert.deepStrictEqual([state(), winner.look], ['over', 'draw']);

// easy sees a line of its own, smart one of the person's coming too
press('Space', 'KeyA');
const best = (look, ...rows) => page.at(`{
  options.look = '${look}';
  plan = { board: [...'${rows.join('')}'].map(letter => letter === '.' ? undefined : letter), side: 'o', weighed: [] };
  plan.unweighed = movesOf(plan.board, 'o');
  weighMoves();
  plan.weighed.filter(({ value }) => value === highest(plan.weighed)).map(({ move }) => move).join();
}`);
assert.strictEqual(page.at('options').look, 'easy');
assert.strictEqual(best('easy', 'oo.', 'o.x', 'x.x'), '2');
assert.strictEqual(best('smart', 'xx.', 'o..', '...'), '2');
page.at('plan = undefined');

// the second pad is the second player's
press('Digit2');
page.pad(1, [0]);
assert.strictEqual(match.made, 0);
page.pad(1, []);
page.pad(0, [0]);
page.pad(0, []);
page.pad(0, [12]);
assert.deepStrictEqual([board(), cursor.row], ['....x....', 2]);
page.pad(1, [12]);
page.pad(1, [0]);
assert.deepStrictEqual([board(), cursor.row], ['.o..x....', 1]);
page.draw();
assert.match(page.html, /<title>Tic-Tac-Toe<\/title>/);

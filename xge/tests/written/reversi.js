// reversi.js
// XML Game Engine
// author: beefviper
// date: Dec 24, 2026

// What reversi.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const [score, options, blacks, whites, winner] = ['score', 'options', 'blacks', 'whites', 'winner'].map(page.at);
const press = (...keys) => keys.forEach(key => { page.tap(key); page.frame(1 / 60); });
const board = () => page.at('Array.from(cells, cell => boardNow()[cell]?.[0] ?? ".").join("")');
const marked = kind => page.at(`${kind}.map(thing => cellOf(thing)).join()`);
// a click in a square: its column and row, counted from 1
const put = (column, row) => {
  page.point(1, 1);
  page.point(100 + 60 * (column - 0.5), 80 + 60 * (row - 0.5));
  page.click(0);
  page.frame(1 / 60);
};
// a board of its own making: some rows, the rest empty
const lay = (...rows) => {
  page.at(`{
    theBlack.length = theWhite.length = 0;
    [...'${rows.join('')}'].forEach((letter, cell) => {
      if (letter !== '.') putOnBoard(letter === 'b' ? makeBlack() : makeWhite(), theBoard, cell);
    });
  }`);
};
page.draw();

// where a disc can go is marked; elsewhere none can
press('Digit2');
assert.deepStrictEqual([state(), marked('putmark'), marked('lastmark')], ['playing', '19,26,37,44', '']);
put(1, 1);
assert.deepStrictEqual([score.black, score.white, blacks.turn], [2, 2, 1]);
page.draw();

// what a disc shuts in turns over
put(4, 3);
page.frame(1 / 60);
assert.deepStrictEqual([score.black, score.white, whites.turn, marked('lastmark')], [4, 1, 1, '19']);
assert.strictEqual(board().slice(16, 40), '...b.......bb......bw...');
assert.strictEqual(marked('putmark'), '18,20,34');
page.draw();

// several ways at once, but only up to a disc of its own
lay('........', '.b.b.b..', '..www...', '.bw.wwww', '..www...', '.b.b....');
page.at('giveTurn(blacks)');
put(4, 4);
assert.strictEqual(board().slice(0, 48), ['........', '.b.b.b..', '..bbb...', '.bbbwwww', '..bbw...', '.b.b....'].join(''));
assert.deepStrictEqual([score.black, score.white], [13, 5]);

// a side that can do nothing passes
lay('.wb.....');
page.at('giveTurn(blacks)');
put(1, 1);
assert.strictEqual(state(), 'over'); // nobody can: the game ends
assert.strictEqual(winner.look, 'black');
press('Space', 'Digit2');
assert.deepStrictEqual([state(), score.black, score.white, marked('lastmark')], ['playing', 2, 2, '']);
lay('.wb....w', '........', '......bw');
put(1, 1);
page.frame(1 / 60);
page.frame(1 / 60);
assert.deepStrictEqual([state(), whites.turn], ['playing', 1]);
lay('bbw.....');
page.frame(1 / 60);
page.frame(1 / 60);
assert.deepStrictEqual([state(), blacks.turn, blacks.look], ['playing', 1, 'again']);
page.draw();

// against the computer: it takes a corner it can have, and a person cannot play for it
while (state() !== 'title') { page.at('push(states.over)'); page.frame(1 / 60); press('Space'); }
press('KeyM', 'Digit1'); // without marks
assert.deepStrictEqual([options.moves, marked('putmark')], [0, '']);
put(4, 3);
page.frame(1 / 60);
assert.deepStrictEqual([marked('putmark'), marked('lastmark')], ['', '19']);
const before = board();
press('Space');
assert.strictEqual(board(), before);
const best = (...rows) => page.at(`{
  plan = { board: [...'${rows.join('')}'].map(letter => ({ b: 'black', w: 'white' })[letter]), side: 'white', weighed: [] };
  plan.unweighed = movesOf(plan.board, 'white');
  weighMoves();
  const best = plan.weighed.filter(({ value }) => value === highest(plan.weighed)).map(({ move }) => move).join();
  plan = undefined;
  best;
}`);
assert.strictEqual(best('........', '.b......', '..w.....', '..bw....', '...bw...', '........', '........', '........'), '0');

// it goes on to the end of the game by itself
for (let i = 0; i < 40000 && state() === 'playing'; ++i) {
  if (blacks.turn) put(1 + Math.floor(Math.random() * 8), 1 + Math.floor(Math.random() * 8));
  else page.frame(1 / 60);
}
assert.strictEqual(state(), 'over');
page.draw();
assert.match(page.html, /<title>Reversi<\/title>/);

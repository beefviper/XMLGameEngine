// crates.js
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

// What crates.xml written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const keys = { u: 'KeyW', d: 'KeyS', l: 'KeyA', r: 'KeyD', '<': 'KeyU', '0': 'KeyR', '1': 'Digit1', ' ': 'Space' };
const play = moves => {
  for (const move of moves) {
    page.key(keys[move], true);
    page.frame(1 / 60);
    page.key(keys[move], false);
    page.frame(1 / 60);
  }
};
const [worker, crates, status, bests, label] = ['worker', 'crates', 'status', 'bests', 'bestlabel'].map(page.at);
const cell = thing => [thing.column, thing.row];
const looks = () => [...crates].map(crate => crate.look);
page.draw();

// a step into a wall is no move, and a crate against one stays with the worker
play('1ulllllrrrd');
assert.deepStrictEqual([cell(worker), status.moves], [[5, 3], 6]);
play('0urrdlllll');
assert.deepStrictEqual([cell(crates[0]), cell(worker), status.moves], [[2, 3], [3, 3], 6]);

// moves taken back one at a time, starting again among them, till none is left
play('<<');
assert.deepStrictEqual([cell(crates[0]), cell(worker), status.moves], [[4, 3], [5, 3], 4]);
play('0<');
assert.deepStrictEqual([cell(crates[0]), cell(worker), status.moves], [[4, 3], [5, 3], 4]);
play('<'.repeat(40));
assert.deepStrictEqual([cell(crates[0]), cell(worker), status.moves], [[4, 3], [3, 3], 0]);
page.takeSounds();

// each room's shortest answer; a crate on its spot looks it
const answers = ['rrr', 'luuldduurrrrdd', 'uuruldrrrurrdulldrrdru', 'luulrddlluulurdrrrrrurd',
  'lluurulrrdrrrduurdddllruulldd', 'ldlluuudddrruuululddddrrurrduuurrdru'];
answers.forEach((answer, i) => {
  assert.strictEqual(page.at('room').number, i + 1);
  assert.strictEqual(label.look, 'none');
  if (i === 1) {
    play('luuldd');
    assert.deepStrictEqual(looks(), ['home', 'crate']);
    play('0');
    assert.deepStrictEqual(looks(), ['crate', 'crate']);
  }
  play(answer);
});
assert.ok(page.at('current() === states.over'));
assert.deepStrictEqual(Object.values(bests), answers.map(answer => answer.length));
assert.strictEqual(page.takeSounds().filter(sound => sound === 'done').length, 6);

// the next game keeps the bests and shows them, started again too, and has
// nothing of the last to take back
play(' 1<');
assert.deepStrictEqual([page.at('room').number, status.moves, cell(worker), label.look], [1, 0, [3, 3], 'shown']);
play('r0');
assert.strictEqual(label.look, 'shown');
play('lrrrr');
assert.strictEqual(bests.room1, 3);
page.draw();

// fivedice.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// What Five Dice written out as a page must do.

'use strict';

const assert = require('assert');
const { open } = require('./page.js');

const page = open(process.argv[2]);
const [card, dice, one, two, onecard, twocard, onturn, pointer] =
  ['card', 'dice', 'one', 'two', 'onecard', 'twocard', 'onturn', 'pointer'].map(page.at);
const tap = name => page.tap(name);
const wait = seconds => { for (let i = 0; i < Math.round(seconds * 60); ++i) page.frame(1 / 60); };
const until = (what, seconds) => {
  for (let i = 0; i < seconds * 60 && !what(); ++i) page.frame(1 / 60);
  assert.ok(what(), String(what));
};
const state = () => page.at('Object.keys(states).find(name => states[name] === current())');
const show = (...worths) => {
  worths.forEach((worth, i) => { dice[i].worth = worth; });
  wait(0.1);
};
const offers = column => [...column].map(box => box.offer);
const looks = things => [...things].map(thing => thing.look);

// two players: nothing is kept or written before the first roll
tap('Digit2');
assert.equal(state(), 'playing');
tap('Digit1');
tap('KeyE');
assert.equal(dice[0].kept, 0);
assert.equal(one[0].filled, 0);

// a roll shows each die its number, and the roller's boxes what they would score
tap('Space');
wait(0.1);
assert.equal(card.rolls, 1);
assert.deepEqual(looks(dice), [...dice].map(die => ['one', 'two', 'three', 'four', 'five', 'six'][die.worth - 1]));
assert.ok(looks(one).every(look => look === 'open'));
assert.ok(looks(two).every(look => look === 'waiting'));

// a kept die is gold and is not rolled again
tap('Digit3');
assert.equal(dice[2].palette.w, page.at('gold'));
const kept = dice[2].worth;
tap('Space');
assert.equal(dice[2].worth, kept);
tap('Digit3');
assert.equal(dice[2].palette.w, 'white');
tap('Space');
tap('Space');
assert.equal(card.rolls, 3);

// what each box pays
show(3, 3, 3, 5, 5);
assert.deepEqual(offers(one), [0, 0, 9, 0, 10, 0, 19, 0, 25, 0, 0, 0, 19]);
show(2, 3, 4, 5, 3);
assert.deepEqual(offers(one), [0, 2, 6, 4, 5, 0, 0, 0, 0, 30, 0, 0, 17]);
show(6, 2, 4, 5, 3);
assert.deepEqual(offers(one).slice(6), [0, 0, 0, 30, 40, 0, 20]);
show(6, 6, 6, 6, 6);
assert.deepEqual(offers(one), [0, 0, 0, 0, 0, 30, 30, 30, 0, 0, 0, 50, 30]);

// up from the first box is the last; a box written stays and the turn passes
tap('KeyW');
assert.equal(card.at, 13);
tap('KeyS');
for (let i = 0; i < 5; ++i) tap('KeyS');
wait(0.1);
assert.equal(card.at, 6);
assert.equal(pointer.y, 290 + 5 * 32);
tap('KeyE');
wait(0.1);
assert.equal(one[5].look, 'written');
assert.equal(onecard.total, 30);
assert.equal(card.player, 2);
assert.equal(onturn.x, 640);
assert.ok([...dice].every(die => die.kept === 0));
assert.equal(card.rolls, 0);

// the second player writes in the second column, and then it is turn two
tap('Space');
show(6, 6, 1, 2, 2);
tap('KeyE');
wait(0.1);
assert.equal(twocard.total, 12);
assert.equal(card.turn, 2);

// a written box takes nothing more, and 63 above the line earn 35
tap('Space');
wait(0.1);
tap('KeyE');
assert.equal(one[5].score, 30);
assert.equal(card.player, 1);
one[4].score = 25;
one[3].score = 8;
wait(0.1);
assert.equal(onecard.total, 63 + 35);

// thirteen turns end it, and all is as it was
card.turn = 14;
wait(0.1);
assert.equal(state(), 'over');
assert.equal(page.at('over.result'), 3);
tap('Space');
assert.equal(state(), 'title');
assert.ok([...one].every(box => box.score === 0 && box.filled === 0 && box.look === 'waiting'));

// against the computer: it thinks first, and a person's keys do nothing on its turn
tap('Digit1');
tap('Space');
wait(0.1);
tap('KeyE');
assert.equal(card.look, 'computer');
tap('Space');
assert.equal(card.rolls, 0);
wait(0.6);
assert.equal(card.rolls, 0);
until(() => card.rolls === 1, 0.5);
until(() => card.player === 1, 40);
assert.equal([...two].filter(box => box.filled).length, 1);

// nobody plays: the computer fills both cards, with a fair score
page.at('newGame()');
tap('Digit0');
until(() => state() === 'over', 600);
assert.ok([...one, ...two].every(box => box.filled === 1));
assert.ok(onecard.total + twocard.total > 120);

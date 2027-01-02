// player.js
// XML Game Engine
// author: beefviper
// date: Dec 25, 2026

// A page web-js wrote, played by the game's own tests: it does what
// xgecli --test --by tells it, a line at a time, and says what is asked
// (docs/reference/tests.md): node player.js <page.html> <answers.js>. What the
// game's things are called is in its answers.js.

'use strict';

const path = require('path');
const readline = require('readline');
const { open, browserStorage } = require('./page.js');

const [file, answers] = process.argv.slice(2);
const { things, maps, scenes } = require(path.resolve(answers));

// Whether what is not known is said on the error output too.
const isTold = Boolean(process.env.TELL);

const keys = {
  space: 'Space', enter: 'Enter', backspace: 'Backspace', tab: 'Tab', escape: 'Escape', pause: 'Pause',
  left: 'ArrowLeft', right: 'ArrowRight', up: 'ArrowUp', down: 'ArrowDown',
  lshift: 'ShiftLeft', rshift: 'ShiftRight', lcontrol: 'ControlLeft', rcontrol: 'ControlRight', lalt: 'AltLeft', ralt: 'AltRight',
  ',': 'Comma', '.': 'Period', '/': 'Slash', '=': 'Equal', '-': 'Minus',
};
// The colors a page may name as the file does; any other it writes as numbers.
const plain = {
  black: '0 0 0', white: '255 255 255', red: '255 0 0', lime: '0 255 0', blue: '0 0 255', yellow: '255 255 0', magenta: '255 0 255', cyan: '0 255 255',
  grey: '128 128 128', orange: '255 165 0', purple: '128 0 128', darkblue: '0 0 139', darkgreen: '0 100 0', forestgreen: '34 139 34',
};
const mouseButtons = { 'mouse.left': 0, 'mouse.middle': 1, 'mouse.right': 2 };

function codeOf(button) {
  if (/^[a-z]$/.test(button)) return `Key${button.toUpperCase()}`;
  if (/^num\d$/.test(button)) return `Digit${button.at(-1)}`;
  if (/^numpad\d$/.test(button)) return `Numpad${button.at(-1)}`;
  if (/^f\d+$/.test(button)) return button.toUpperCase();
  return keys[button];
}

// A name of the file as the page writes it: half-open is halfOpen.
const camel = name => name.replace(/[-. ]+(\w)/g, (_, letter) => letter.toUpperCase());

// The same random numbers for a play begun from the same seed.
const seeding = seed => `{
  let state = ${Number(seed)} >>> 0;
  Math.random = () => {
    state = state + 0x6D2B79F5 >>> 0;
    let mixed = Math.imul(state ^ state >>> 15, state | 1);
    mixed ^= mixed + Math.imul(mixed ^ mixed >>> 7, mixed | 61);
    return ((mixed ^ mixed >>> 14) >>> 0) / 2 ** 32;
  };
}`;

let page;
let storage;
let rows = {};

function begin(seed, kept = browserStorage()) {
  storage = kept;
  hasStopped = false;
  placed.clear();
  for (const list of listed) list.numbers = [];
  page = open(file, storage, { before: seeding(seed), changed: script => withTakenOut(withRows(script)) });
  pads = { pad1: padAt(0), pad2: padAt(1) };
  Object.values(pads).forEach(readPad);
  // a browser lets it be heard once a key has been pressed: one was, before the test
  if (isThere('sounds')) page.at('speakers ??= new AudioContext()');
  // a page has always played a little before a key is pressed
  page.frame(0);
  page.draw();
  settle();
}

// The page's script with other rows on some of its maps.
function withRows(script) {
  let changed = script;
  for (const [map, lines] of Object.entries(rows)) {
    const name = maps[map.split('.').at(-1)];
    const written = new RegExp(`(\\nconst ${name} = \\{(?:\\n  .*)*?\\n  rows: )(?:\\[[^\\]]*\\]|Array\\(\\d+\\)\\.fill\\('[^']*'\\))`);
    changed = changed.replace(written, (_, before) => `${before}[\n${lines.map(line => `    '${line.replaceAll('\\', '\\\\')}',\n`).join('')}  ]`);
    // and those each scene has of its own for it
    const ofScene = new RegExp(`(\\n    ${name}: )\\[[^\\]]*\\]`, 'g');
    changed = changed.replace(ofScene, (_, before) => `${before}[${lines.map(line => `'${line.replaceAll('\\', '\\\\')}'`).join(', ')}]`);
    // a map that is empty as it starts, where the page has no way to lay it
    const start = new RegExp(`(\\nfunction start${name[0].toUpperCase()}${name.slice(1)}\\(\\) \\{(?:\\n  .*)*)\\n\\}`);
    if (!/\.letters\[letter\]\?\.|\n  layOut\(/.test(script.match(start)?.[0])) {
      changed = changed.replace(start, (_, before) => `${before}
  ${name}.rows.forEach((letters, row) => [...letters].forEach((letter, column) => {
    const thing = ${name}.letters?.[letter]?.();
    if (thing) putInCell(thing, ${name}, column + 1, row + 1);
  }));
}`);
    }
  }
  return changed;
}

// What a test takes out of play comes back as it is started again, though the game
// itself never takes it out. Until then it meets nothing.
function withTakenOut(script) {
  return things.filter(({ make }) => !make).reduce((changed, { is, list }) => (
    changed.replace(new RegExp(`\\nfunction start${(is ?? list)[0].toUpperCase()}${(is ?? list).slice(1)}\\(\\) \\{\\n`), `$&  for (const each of [${is ?? list}].flat()) if (each.takenOut) each.takenOut();\n`)
  ), script.replace('    if (met.has(pair)) continue;\n', '$&    if (pair.thing.takenOut || pair.other?.takenOut) continue;\n'));
}

function takeOut(thing) {
  const { visible } = thing;
  thing.visible = false;
  if (thing.carried) page.at('letDrop')(thing);
  thing.takenOut = () => {
    delete thing.takenOut;
    if (visible === undefined) delete thing.visible;
    else thing.visible = visible;
  };
}

// Whatever the page says of an expression, or nothing where it has no such thing.
function said(expression) {
  try {
    return page.at(expression);
  } catch (error) {
    if (error.name === 'ReferenceError') return undefined;
    throw error;
  }
}

const isThere = name => said(`typeof ${name}`) !== 'undefined';

// The lists of what comes and goes, one for each look where those are the kinds:
// { called: 'playing.ember', its, look, numbers: [{ thing, isThere }] }.
const listed = [];
for (const its of things.filter(({ make, shapes }) => make || shapes)) {
  for (let turn = 0; turn < its.turns; ++turn) listed.push({ called: `${its.state}.${its.name}.${turn + 1}`, its, turn, numbers: [] });
  if (its.turns) continue;
  for (const look of its.shapes ?? (its.kinds ? its.looks : [undefined])) {
    listed.push({ called: [its.state, its.scene, look ?? its.name].filter(Boolean).join('.'), its, look, numbers: [] });
  }
}

const inList = ({ its, look, turn }) => (turn === undefined ? ofLook(its, look) : page.at(its.list).filter(thing => turnOf(its, thing) === turn));

// Which of those made in turn one is: all that nobody asked about yet were made last.
const turnsKnown = new WeakMap();
function turnOf(its, thing) {
  if (!turnsKnown.has(thing)) {
    const fresh = page.at(its.list).filter(each => !turnsKnown.has(each));
    fresh.forEach((each, i) => turnsKnown.set(each, (page.at(its.made) - fresh.length + i) % its.turns));
  }
  return turnsKnown.get(thing);
}

const ofLook = (its, look) => page.at(its.list).filter(thing => !look || (its.shapes ? shapeOf(thing) : thing.look) === camel(look));

// Which of the shapes a piece is: the one of the same places, before it has turned.
const shapesKnown = new WeakMap();
function shapeOf(piece) {
  if (!shapesKnown.has(piece)) {
    const places = rows => rows.flatMap((letters, down) => [...letters].map((letter, across) => (letter === '.' ? '' : `${across} ${down} ${letter}`))).filter(Boolean).join();
    const its = piece.places.map(({ across, down, letter }) => `${across} ${down} ${letter}`).join();
    shapesKnown.set(piece, Object.entries(page.at('shapes')).find(([, rows]) => places(rows) === its)?.[0]);
  }
  return shapesKnown.get(piece);
}

// What came takes the lowest number free. What went leaves its own once a frame has
// passed, as in the engine.
function settle(afterFrame) {
  for (const list of listed) {
    const { numbers } = list;
    const all = inList(list);
    const wereThere = numbers.some(slot => slot.isThere);
    for (const slot of numbers) slot.isThere = all.includes(slot.thing);
    // a map laid anew
    if (list.its.map && wereThere && all.length && !numbers.some(slot => slot.isThere)) numbers.length = 0;
    for (const thing of all) {
      if (numbers.some(slot => slot.thing === thing)) continue;
      if (hasStopped) placed.add(thing);
      const free = numbers.find(slot => slot.isFree);
      if (free) Object.assign(free, { thing, isThere: true, isFree: false });
      else numbers.push({ thing, isThere: true });
    }
    if (afterFrame) for (const slot of numbers) slot.isFree = !slot.isThere;
  }
}

function currentScene() {
  if (!scenes) return '';
  const now = page.at(scenes.one);
  return Object.entries(page.at(scenes.all)).find(([, scene]) => scene === now)?.[0] ?? '';
}

// The part of the page that a thing of the file is: { its, thing, isThere }. The
// name begins with its state's, and its scene's and its map's where it is of one.
function find(name) {
  const words = name.split('.');
  const state = things.some(its => its.state === words[0]) ? words[0] : undefined;
  const last = Number(words.at(-1));
  const list = listed.find(({ called }) => called === (last ? words.slice(0, -1).join('.') : name));
  if (list) return { its: list.its, ...(list.numbers[(last || 1) - 1] ?? { thing: {}, isThere: false }) };
  let missing;
  for (let from = state ? 1 : 0; from < words.length; ++from) {
    const scene = words.slice(1, from).find(isScene);
    for (const its of things) {
      if (its.state !== state || (its.scene && scene && its.scene !== scene)) continue;
      const called = words.slice(from);
      if (its.names?.includes(called[0])) called.splice(0, 1, ...its.name.split('.'), its.names.indexOf(called[0]) + 1);
      const itsWords = its.name.split('.');
      const at = called.slice(itsWords.length).map(Number);
      if (at.some(Number.isNaN) || itsWords.some((word, i) => word !== called[i])) continue;
      const found = partOf(its, at);
      if (found) return { its, ...found, isThere: found.isThere && (!scene || Boolean(its.scene) || scene === currentScene()) };
      missing ??= { its, thing: {}, isThere: false };
    }
  }
  return missing;
}

const isScene = name => scenes && name in page.at(scenes.all);

function partOf(its, at) {
  if (its.is) return { thing: page.at(its.is), isThere: true };
  const all = page.at(its.list);
  const [column, row] = at.length > 1 ? at : its.columns && its.rows && its.columns === 1 ? [1, at[0]] : [at[0] ?? 1, 1];
  const thing = all[(row - 1) * (its.columns ?? all.length) + column - 1];
  return thing && { thing, isThere: true };
}

const fields = {
  'velocity.x': 'velocityX', 'velocity.y': 'velocityY', 'acceleration.x': 'accelerationX', 'acceleration.y': 'accelerationY',
};

// What a holder has just now, a hand too.
const has = holder => holder.has ?? (Array.isArray(holder.held) ? holder.held : undefined);

// The numbers the game works out for a holder: the page has functions for some.
const ofHolders = {
  held: holder => has(holder).length,
  cards: holder => has(holder).length,
  hidden: holder => has(holder).filter(({ look }) => look === 'back').length,
  selected: holder => has(holder).filter(({ selected }) => selected).length,
  pattern: (holder, shared) => page.at('bestOf')([...holder.has, ...shared]).pattern,
  // small enough for the engine's numbers
  strength(holder, shared) {
    const { pattern, worths } = page.at('bestOf')([...holder.has, ...shared]);
    return worths.reduce((strength, worth) => strength * 15 + worth, pattern);
  },
  odds: holder => page.at('oddsOf')(holder),
  tricks: holder => page.at('reckon')(holder),
};

function numberOf({ its, thing }, variable) {
  if (its.columns && variable === 'column') return page.at(its.list).indexOf(thing) % its.columns + 1;
  if (thing.ends) return boxOf(thing.ends())[variable];
  if ((variable === 'untyped' || variable === 'length') && thing[variable] === undefined) return thing.word?.length;
  if (variable === 'moves' && thing.map) return movesOf(thing);
  if (variable === 'covered' && thing.map) return Number(piecesOnMaps().some(other => other !== thing && other.column === thing.column && other.row === thing.row));
  if (isThere('taking') && has(thing) && variable === 'lead') return has(thing)[0]?.suit ?? 0;
  if (isThere('taking') && has(thing) && variable === 'winner') return page.at('players').indexOf(page.at('taking')(thing)?.by) + 1;
  if (variable === 'marked' && its.menu) return page.at(its.menu).marked;
  if (variable === 'laidoff') return page.at('laidOff')(thing, holders().find(each => 'deadwood' in each && each !== thing));
  if (variable === 'calling') return Number(page.at('isCalling')(thing));
  if (variable === 'repeats') return page.at('repeats');
  if (variable === 'quiet') return page.at('quiet');
  if (variable === 'arrived') return arrivedOf(thing);
  if (variable === 'person') return Number(page.at('players').indexOf(thing) < page.at('people'));
  if (has(thing) && variable in ofHolders) return ofHolders[variable](thing, its.shares ? page.at(its.shares).has : []);
  if (has(thing) && variable.startsWith('top.')) return Number(has(thing).at(-1)?.[camel(variable.slice(4))] ?? 0);
  if (variable === 'speed' && thing.speed === undefined) return Math.hypot(thing.velocityX ?? 0, thing.velocityY ?? 0);
  if (thing.body && (variable === 'resting' || variable === 'struck')) return thing.body[variable];
  if (thing.tie && (variable === 'tied' || variable === 'pull')) return thing.tie[variable];
  if (variable === 'altitude') return thing.altitude ?? thing.lift ?? 0;
  if (variable === 'heading' && thing.heading !== undefined) return (Number(thing.heading) % 360 + 360) % 360;
  const number = thing[fields[variable] ?? camel(variable)];
  if (number === undefined && has(thing) && isThere(`${camel(variable)}Of`)) return page.at(`${camel(variable)}Of`)(thing);
  if (typeof number === 'function') return Number(number());
  if (number === undefined && /^velocity|^acceleration/.test(variable)) return 0;
  return number === undefined ? undefined : Number(number);
}

// What is drawn from the middle of one thing to another's.
function boxOf([one, other]) {
  if (!one || !other) return {};
  const xs = [one, other].map(({ x, width }) => x + width / 2);
  const ys = [one, other].map(({ y, height }) => y + height / 2);
  return { x: Math.min(...xs), y: Math.min(...ys), width: Math.abs(xs[0] - xs[1]), height: Math.abs(ys[0] - ys[1]) };
}

// How many ways a piece can go: a piece that is only put, how many its side can.
function movesOf(piece) {
  if (isThere('movesFrom')) return page.at('movesFrom')(piece).length;
  const board = page.at('boardNow()');
  const goes = said('canGo') ?? said('goesFrom');
  return goes ? goes(board, page.at('cellOf')(piece)).length : page.at('movesOf')(board, piece.kind).length;
}

// Whether a piece lies where its side is going.
const arrivedOf = piece => Number(Object.entries(page.at('goals')).some(([side, goal]) => side === piece.kind && goal.includes(page.at('cellOf')(piece))));

const piecesOnMaps = () => Object.values(maps).filter(isThere).flatMap(map => page.at(map).things.flat()).filter(({ kind }) => kind);

const lookOf = thing => thing.looks?.[thing.look] ?? thing;

// What a page shows of its words, in the order they are read.
function readOf({ set, at, shown }) {
  let left = Math.floor(shown);
  let words = '';
  for (const { text, goesOn } of set.parts.filter(part => part.page === at)) {
    const letters = [...text].slice(0, left);
    if (!letters.length) break;
    left -= letters.length;
    words += `${words && !goesOn ? ' ' : ''}${letters.join('')}`;
  }
  return words;
}

// All that is drawn, from the back.
function drawn() {
  const state = page.at('typeof current === "undefined" ? { things } : current()');
  const behind = (state.behind ?? []).map(name => page.at(`states[${JSON.stringify(name)}]`));
  return [...behind, state].flatMap(each => [...each.things].flat(Infinity)).filter(isDrawn);
}

// What is dark is not, nor a line with nothing at one of its ends.
const isDrawn = thing => thing.visible !== false && !(thing.dark && !thing.lit) && (!thing.ends || thing.ends().every(end => end && end.visible !== false));

function memberName(its, at) {
  const front = [its.state, its.scene].filter(Boolean);
  if (its.names) return [...front, its.names[at]].join('.');
  const place = its.columns && its.rows ? [at % its.columns + 1, Math.floor(at / its.columns) + 1] : [at + 1];
  return [...front, its.name, ...place].join('.');
}

function nameOf(thing) {
  for (const its of things) {
    const front = [its.state, its.scene].filter(Boolean).concat(its.name).join('.');
    if (its.is) {
      if (page.at(its.is) === thing) return front;
      continue;
    }
    if (its.make) continue;
    const at = page.at(its.list).indexOf(thing);
    if (at >= 0) return memberName(its, at);
  }
  for (const { called, numbers } of listed) {
    const at = numbers.findIndex(each => each.isThere && each.thing === thing);
    if (at >= 0) return `${called}.${at + 1}`;
  }
  return '';
}

// All that holds others: the piles, and the hands that carry from one to another.
const holders = () => things.flatMap(({ is, list }) => (is ? [page.at(is)] : page.at(list))).filter(has);

const yes = so => (so ? 'yes' : 'no');

const told = {
  begin(seed) { begin(seed); rows = {}; },
  restart() { page.leave(); begin(1, storage); },
  rows(map, ...lines) { rows[map] = lines; },
  press(button) { return press(button, true); },
  release(button) { return press(button, false); },
  // words have a size once they are drawn
  point(x, y) { page.draw(); page.point(Number(x), Number(y)); },
  stick(pad, x, y) {
    const [number, second] = pad.split('.');
    const its = pads[number];
    its.stick.splice(second ? 2 : 0, 2, Number(x), Number(y));
    readPad(its);
  },
  frame(seconds) {
    // what was put somewhere has moved, so it meets what is there: at a speed of next to nothing
    const still = [...placed].filter(thing => !thing.velocityX && !thing.velocityY).map((thing, i) => ({ thing, was: thing.velocityX, now: (i + 1) * barely }));
    for (const { thing, now } of still) thing.velocityX = now;
    placed.clear();
    page.frame(Number(seconds));
    for (const { thing, was, now } of still) if (thing.velocityX === now) thing.velocityX = was;
    page.draw();
  },
  set(name, variable, number) {
    const found = find(name);
    const field = fields[variable] ?? camel(variable);
    if (found && !found.isThere && found.its.list) return 'yes';
    if (found && variable === 'quiet' && isThere('quiet')) {
      page.at(`quiet = ${Number(number)}`);
      return 'yes';
    }
    if (!found || typeof found.thing[field] === 'function' || numberOf(found, variable) === undefined) return '?';
    found.thing[field] = Number(number);
    if (field === 'x' || field === 'y') placed.add(found.thing);
    if (field.startsWith('velocity') && Number(number) === 0) hasStopped = true;
    return 'yes';
  },
  die(name) {
    const { its, thing } = find(name) ?? {};
    if (!thing) return '?';
    if (its.make && isThere('despawn')) page.at('despawn')(page.at(its.list), thing);
    else if (its.make) page.at(its.list).splice(page.at(its.list).indexOf(thing), 1);
    else takeOut(thing);
    return 'yes';
  },
  lay(name, into, look) {
    const card = find(name)?.thing;
    const holder = find(into)?.thing;
    if (!card || !holder || !has(holder)) return '?';
    const from = holders().find(each => has(each).includes(card));
    if (from) has(from).splice(has(from).indexOf(card), 1);
    page.at('lay')([card], holder, look ? camel(look) : undefined);
    if (from?.has) page.at('layOut')(from);
    return 'yes';
  },
  word(name, word) {
    const { thing } = find(name) ?? {};
    if (thing?.word === undefined) return '?';
    thing.word = word;
    return 'yes';
  },
  become(name, look) {
    const { thing } = find(name) ?? {};
    if (!thing) return '?';
    if (isThere('become')) page.at('become')(thing, camel(look));
    else thing.look = camel(look);
    return 'yes';
  },
  spawn(name, ...said) {
    const list = listed.find(({ called }) => called === name);
    if (!list) return '?';
    const at = Object.fromEntries(said.flatMap((word, i) => (i % 2 ? [] : [[word, said[i + 1]]])));
    for (let i = 0; i < Number(at.count ?? 1); ++i) {
      const thing = page.at(list.its.make)(list.look && camel(list.look));
      if (!thing) return yes(i > 0);
      if (list.its.kinds) thing.look = camel(list.look);
      for (const word of ['x', 'y', 'velocity.x', 'velocity.y']) if (word in at) thing[fields[word] ?? word] = Number(at[word]);
      if ('middle.x' in at) thing.x = Number(at['middle.x']) - thing.width / 2;
      if ('middle.y' in at) thing.y = Number(at['middle.y']) - thing.height / 2;
      if ('column' in at) page.at('putInCell')(thing, page.at(maps[at.into ?? list.its.map]), Number(at.column), Number(at.row));
    }
    return 'yes';
  },
  reveal(count, ...names) {
    const out = names.map(name => find(name)?.thing).filter(thing => thing?.visible === false);
    for (const thing of out.slice(0, Number(count))) {
      thing.takenOut?.();
      thing.visible = true;
    }
  },
  send(from, into, count, look) {
    const holder = find(from)?.thing;
    const other = find(into)?.thing;
    if (!holder || !other || !isThere('send')) return '?';
    const sent = has(holder).slice(count === 'all' ? 0 : -Number(count));
    const is = page.at('send')(holder, other, sent.length) !== false;
    if (look) for (const card of sent) card.look = camel(look);
    return yes(is);
  },
  trigger(name, action) {
    const { its, thing } = find(name) ?? {};
    const does = its?.actions?.[action];
    if (!does || !isThere(does)) return '?';
    return yes(page.at(does)(thing) !== false);
  },
  pass() { return isThere('pass') ? yes(page.at('pass')(page.at('players').find(({ turn }) => turn)) !== false) : '?'; },
  push(state) { page.at(`push(states.${camel(state)})`); },
  enter(scene) { page.at(scenes.enter)(scene.split('.').at(-1)); },
  quiet() { page.takeSounds(); heard = new Set(); },
};

const asked = {
  names() {
    return things.filter(({ make }) => !make).flatMap(its => (
      its.is ? [[its.state, its.scene, its.name].filter(Boolean).join('.')] : page.at(its.list).map((_, at) => memberName(its, at))
    )).join('\t');
  },
  copies() {
    return listed.map(({ called, numbers }) => [called, ...numbers.flatMap(({ isThere: is }, i) => (is ? [i + 1] : []))].join(' ')).join('\t');
  },
  maps() {
    const named = Object.entries(maps).filter(([, map]) => isThere(map)).map(([name, map]) => [name, page.at(map)]);
    return listed.flatMap(({ called, its, numbers }) => numbers.flatMap(({ thing, isThere: is }, i) => {
      const on = is && named.find(([, map]) => map === thing.map)?.[0];
      return on && on !== its.map ? [`${called}.${i + 1} ${on}`] : [];
    })).join('\t');
  },
  state() {
    if (!isThere('states')) return things.find(({ state }) => state).state;
    const now = page.at('Object.keys(states).find(name => states[name] === current())');
    return things.map(({ state }) => state).find(state => state && camel(state) === now) ?? now;
  },
  scene(state) { return scenes?.state === state ? `${state}.${currentScene()}` : '?'; },
  number(name, variable) {
    const found = find(name);
    const number = found && numberOf(found, variable);
    return number === undefined || Number.isNaN(number) ? undefined : String(number);
  },
  shown(name) {
    const found = find(name);
    return found && yes(found.isThere && drawn().includes(found.thing));
  },
  look(name) {
    const { its, thing } = find(name) ?? {};
    if (!its) return undefined;
    if (!its.looks) return '';
    return its.looks.find(look => camel(look) === thing.look) ?? thing.look ?? its.looks[0];
  },
  reads(name) {
    const { thing } = find(name) ?? {};
    return thing?.reading ? readOf(thing.reading) : thing && lookOf(thing).words?.(thing);
  },
  holder(name) {
    const { thing } = find(name) ?? {};
    const holder = thing && holders().find(each => has(each).includes(thing));
    return holder ? nameOf(holder) : '';
  },
  cell(name) {
    const { thing } = find(name) ?? {};
    return thing?.column === undefined ? '?' : `${thing.column} ${thing.row}`;
  },
  colors(name) {
    const { thing } = find(name) ?? {};
    if (!thing) return undefined;
    const { color, style, picture, animation, palette } = { ...thing, ...lookOf(thing) };
    const pictures = [picture, ...(animation?.frames ?? [])].map(each => (typeof each === 'function' ? each() : each)).filter(Boolean);
    const written = thing.reading ? thing.reading.set.parts.map(part => part.style.color) : [style?.color];
    const all = [color, ...written, ...pictures.flatMap(each => [each.color, ...Object.values({ ...each.colors, ...palette })])];
    return all.filter(Boolean).map(each => plain[each] ?? each.match(/\d+/g)?.join(' ')).filter(Boolean).join('\t');
  },
  mirrored(name) {
    const { thing } = find(name) ?? {};
    return thing && yes(thing.mirror !== undefined && thing.toward === thing.mirror);
  },
  sounds() {
    page.takeSounds().forEach(name => heard.add(name));
    // the speakers' clock stands still here, so one that ends later goes round and round
    const round = Object.entries(isThere('sounds') ? page.at('sounds') : {}).filter(([, { loop, ends }]) => loop && ends > 0);
    return [...new Set([...heard, ...round.map(([name]) => name)])].join('\t');
  },
  particles(kind) {
    const its = page.at('flying').filter(cloud => cloud.kind === page.at('particles')[camel(kind)]);
    return String(its.flatMap(({ dots }) => dots).reduce((many, { count }) => many + (count ?? 1), 0));
  },
  drawn() { return drawn().map(nameOf).filter(Boolean).join('\t'); },
};

// What a test has put somewhere since the frame before, and what came since where it has
// stopped something that never stands still by itself.
const placed = new Set();
let hasStopped = false;
const barely = 1e-7;

// What has sounded since the test was quiet last.
let heard = new Set();

// The buttons down on each pad, by the browser's numbers, and how far its
// sticks are pushed, the left one and then the right.
let pads;
const padAt = index => ({ index, down: new Set(), stick: [0, 0, 0, 0] });

// A page that takes no pad does nothing with one.
function readPad({ index, down, stick }) {
  if (isThere('readPads')) page.pad(index, [...down], stick);
}

function pressPad(button, isDown) {
  const [pad, name] = button.split('.');
  const number = ['a', 'b', 'x', 'y', 'lb', 'rb', , , 'back', 'start', , , 'up', 'down', 'left', 'right'].indexOf(name);
  // the right stick's ways are how far it is pushed
  const pushed = { up2: [3, -1], down2: [3, 1], left2: [2, -1], right2: [2, 1] }[name];
  if (pushed) {
    const [axis, far] = pushed;
    pads[pad].stick[axis] = isDown ? far : 0;
    readPad(pads[pad]);
    return 'yes';
  }
  if (number < 0) return '?';
  if (isDown) pads[pad].down.add(number);
  else pads[pad].down.delete(number);
  readPad(pads[pad]);
  return 'yes';
}

function press(button, isDown) {
  if (/^pad[12]\./.test(button)) return pressPad(button, isDown);
  if (button in mouseButtons) {
    page.mouse(mouseButtons[button], isDown);
    return 'yes';
  }
  const code = codeOf(button);
  if (!code) return '?';
  page.key(code, isDown);
  return 'yes';
}

function answer(line) {
  const [what, ...words] = line.split('\t');
  let answered;
  if (what in told) {
    answered = told[what](...words) ?? 'yes';
    if (what !== 'rows') settle(what === 'frame');
  } else if (what in asked) {
    answered = asked[what](...words) ?? '?';
  } else {
    answered = '?';
  }
  if (answered === '?' && isTold) console.error(`? ${line}`);
  return answered;
}

readline.createInterface({ input: process.stdin }).on('line', line => {
  let answered;
  try {
    answered = answer(line);
  } catch (error) {
    if (isTold) console.error(error.stack.split('\n').slice(0, 4).join('\n'), '\n  at', line);
    answered = '?';
  }
  process.stdout.write(`${answered}\n`);
});

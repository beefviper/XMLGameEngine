<?xml version="1.0" encoding="UTF-8"?>
<!-- routes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A race: pieces of two sides that go along a <route> of cells by <steps>, as far as
     the dice in a holder say, and may <hit> one of the other side that stands alone. The
     rules see the board as how many pieces each side has at each place of its route:

       boardNow()                   { red: [0, 2, …], white: [0, 2, …] }
       movesOf(board, side, dice)   what a side can do: from where to where, by which die
       after(board, side, move)     the board once it is done

     Cells are as tall as several pieces, which lie in them one after another. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="routes" select="$sided/moves/route" />
  <xsl:variable name="routed" select="boolean($routes)" />
  <xsl:variable name="race-dice" select="$seen-holders[@name = $sided[1]/moves/steps/@holder]" />
  <xsl:variable name="race-used" select="$seen-holders[@name = $sided[1]/moves/steps/@into]" />

  <xsl:template match="moves/route" mode="knows">
    <xsl:choose>
      <xsl:when test="count($routes) != 2 or count($sided) != 2 or $sided/moves[count(*) != 3 or not(route and steps and hit)]">of some pieces only, or beside other moves</xsl:when>
      <xsl:when test="$looked">of pieces of several looks</xsl:when>
      <xsl:when test="$board/checks">on a board that is checked for something else</xsl:when>
      <xsl:when test="not(start and end/home and row) or end/home != $routes[1]/end/home">with no start, or no end</xsl:when>
      <xsl:when test="*[not(self::start or self::end or self::row[from and to])]">that goes down columns</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="route//* | route//@*" mode="knows"><xsl:if test="not(*) and not(string(number(.)) != 'NaN')">worked out</xsl:if></xsl:template>
  <xsl:template match="moves/steps" mode="knows">
    <xsl:choose>
      <xsl:when test="@holder != $sided[1]/moves/steps/@holder or @into != $sided[1]/moves/steps/@into">by other dice than the other side</xsl:when>
      <xsl:when test="not($race-dice and $race-used)">by what lies in no holder</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="moves/steps/@* | moves/hit/@class" mode="knows" />
  <xsl:template match="moves/hit" mode="knows"><xsl:if test="not(@class = $sided/@class) or @class = ancestor::group[1]/@class">of what is not the other side</xsl:if></xsl:template>

  <!-- <cells><height>6</height></cells>: each as tall as so many tiles -->
  <xsl:variable name="tall" select="$maps/cells/height" />
  <xsl:template match="map/cells[height][not(@* | *[not(self::height)])]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="$maps[cells/height][not(cells/height = $tall[1])]">in two sizes</xsl:when>
      <xsl:when test="../rows and ../rows mod height != 0 or ../row and count(../row) mod height != 0">that are not whole</xsl:when>
      <xsl:when test="..//collisions or ..//go or ..//move[@direction] or ..//shape">where things meet</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map/cells/height" mode="knows"><xsl:if test="not(. &gt; 1)">worked out</xsl:if></xsl:template>

  <!-- how far they have still to go: a number of each player -->
  <xsl:variable name="pips-read" select="$routed and (//text()[contains(., '.pips')] or //@variable[contains(., 'pips')])" />
  <xsl:template match="member" mode="pips-field">
    <xsl:param name="indent" />
    <xsl:if test="$pips-read and owns/@class"><xsl:value-of select="concat($indent, 'pips: 0,&#10;')" /></xsl:if>
  </xsl:template>

  <!-- [...along(2, 13, 8), …]: the cells of a route -->
  <xsl:template match="route" mode="cells-of">
    <xsl:for-each select="start | row | end">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:choose>
        <xsl:when test="self::row"><xsl:value-of select="concat('...along(', @number, ', ', number(from), ', ', number(to), ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('...along(', number(row), ', ', number(column), ')')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="routes">
    <xsl:variable name="one" select="$sides[1]" />
    <xsl:variable name="two" select="$sides[2]" />
    <xsl:text>
// The board: rows of cells, counted from 0, one row after the other.
const boardColumns = </xsl:text><xsl:value-of select="$across-board" /><xsl:text>;

function cellOf({ column, row }) {
  return (row - 1) * boardColumns + column - 1;
}

// A thing into a cell of the board, or of a map that lies as it does.
function putOnBoard(thing, map, cell) {
  putInCell(thing, map, cell % boardColumns + 1, Math.floor(cell / boardColumns) + 1);
}

// The cells of a row from one column to another, either way.
function along(row, from, to = from) {
  const way = Math.sign(to - from);
  return Array.from({ length: Math.abs(to - from) + 1 }, (_, i) =&gt; cellOf({ column: from + i * way, row }));
}

// The way each side goes, cell after cell: from where one that was hit waits to where
// they leave the board.
const routes = {
</xsl:text>
    <xsl:for-each select="$sided"><xsl:value-of select="concat('  ', @class, ': [')" /><xsl:apply-templates select="moves/route" mode="cells-of" /><xsl:text>],&#10;</xsl:text></xsl:for-each>
    <xsl:text>};
const lastPlace = routes.</xsl:text><xsl:value-of select="$one" /><xsl:text>.length - 1;
const home = </xsl:text><xsl:value-of select="number($routes[1]/end/home)" /><xsl:text>; // how near the end all must be before any leaves the board

function otherSide(side) {
  return side === '</xsl:text><xsl:value-of select="concat($one, $quote, ' ? ', $quote, $two, $quote, ' : ', $quote, $one)" /><xsl:text>';
}

// Where on the other side's route each place of a side's is; -1 if it is not on it.
const facing = {
  </xsl:text><xsl:value-of select="concat($one, ': routes.', $one, '.map(cell =&gt; routes.', $two, '.indexOf(cell)),&#10;  ', $two, ': routes.', $two, '.map(cell =&gt; routes.', $one, '.indexOf(cell)),')" /><xsl:text>
};

// The board as the rules see it: how many pieces each side has at each place of its
// route.
function boardNow() {
  const board = { </xsl:text><xsl:value-of select="concat($one, ': routes.', $one, '.map(() =&gt; 0), ', $two, ': routes.', $two, '.map(() =&gt; 0)')" /><xsl:text> };
  for (const piece of </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat()) ++board[piece.kind][placeOf(piece)];
  return board;
}

function placeOf(piece) {
  return routes[piece.kind].indexOf(cellOf(piece));
}

// Where a side's piece comes to by so many steps, if it may: one that was hit goes before
// any other, two of the other side keep a cell shut, and none leaves the board until all
// are near the end; by more steps than it needs only the one furthest back.
function landing(board, side, from, steps) {
  const mine = board[side];
  const to = from + steps;
  if (!mine[from] || from === lastPlace || from &gt; 0 &amp;&amp; mine[0]) return undefined;
  if (to &lt; lastPlace) return board[otherSide(side)][facing[side][to]] &gt; 1 ? undefined : to;
  const behind = to &gt; lastPlace ? Math.max(from, lastPlace - home) : lastPlace - home;
  return mine.slice(0, behind).some(Boolean) ? undefined : lastPlace;
}

// The board once a side's piece has gone from one place to another. One of the other side
// that stood there alone starts again.
function after(board, side, { from, to }) {
  const mine = [...board[side]];
  const theirs = [...board[otherSide(side)]];
  --mine[from];
  ++mine[to];
  const met = facing[side][to];
  if (theirs[met]) {
    --theirs[met];
    ++theirs[0];
  }
  return { [side]: mine, [otherSide(side)]: theirs };
}

// What a side can do with its dice, lowest die first: each move leads to a board and the
// dice left. It must play as many as it can, and the highest when it can play but one.
function movesOf(board, side, dice) {
  const most = mostPlayed(board, side, dice);
  const moves = [];
  for (const { die, left } of eachDie(dice)) {
    for (let from = 0; from &lt; lastPlace; ++from) {
      const to = landing(board, side, from, die);
      if (to === undefined) continue;
      const next = after(board, side, { from, to });
      if (1 + mostPlayed(next, side, left) === most) moves.push({ from, to, die, next, left });
    }
  }
  return most &gt; 1 ? moves : moves.filter(({ die }) =&gt; die === Math.max(...moves.map(({ die }) =&gt; die)));
}

// Each different die, with those that are left once it is played.
function eachDie(dice) {
  return dice.map((die, i) =&gt; ({ die, left: dice.filter((_, other) =&gt; other !== i) }))
    .filter(({ die }, i) =&gt; dice.indexOf(die) === i);
}

// How many of the dice can be played, one after another. What was worked out is kept.
const playedBefore = new Map();
function mostPlayed(board, side, dice) {
  const key = JSON.stringify([board, side, dice]);
  if (playedBefore.size &gt; 50000) playedBefore.clear();
  if (!playedBefore.has(key)) playedBefore.set(key, workOutMost(board, side, dice));
  return playedBefore.get(key);
}

function workOutMost(board, side, dice) {
  let most = 0;
  for (const { die, left } of eachDie(dice)) {
    for (let from = 0; from &lt; lastPlace; ++from) {
      const to = landing(board, side, from, die);
      if (to === undefined) continue;
      most = Math.max(most, 1 + mostPlayed(after(board, side, { from, to }), side, left));
      if (most === dice.length) return most;
    }
  }
  return most;
}

function diceNow() {
  return </xsl:text><xsl:apply-templates select="$race-dice" mode="called" /><xsl:text>.has.map(({ worth }) =&gt; worth).sort((one, other) =&gt; one - other);
}

// What the one whose turn it is can do now, worked out again when anything has changed.
let movesNow = { key: undefined, moves: [] };
function movesOnTurn() {
  const [board, side, dice] = [boardNow(), onTurn().owns, diceNow()];
  const key = JSON.stringify([board, side, dice]);
  if (movesNow.key !== key) movesNow = { key, moves: movesOf(board, side, dice) };
  return movesNow.moves;
}
</xsl:text>
    <xsl:if test="$routed-tests[@total = 'lowest']"><xsl:text>
// How far along its route a side's hindmost piece is</xsl:text><xsl:if test="$routed-tests[@total = 'highest']">, and its foremost</xsl:if><xsl:text>.
function hindmost(side) {
  return boardNow()[side].findIndex(Boolean);
}
</xsl:text></xsl:if>
    <xsl:if test="$routed-tests[@total = 'highest']"><xsl:text>
function foremost(side) {
  return boardNow()[side].findLastIndex(Boolean);
}
</xsl:text></xsl:if>
    <xsl:if test="$pips-read or $strategy/race"><xsl:text>
// How many cells a side's pieces have still to go, all together.
function pipsOf(board, side) {
  return board[side].reduce((sum, many, place) =&gt; sum + many * (lastPlace - place), 0);
}
</xsl:text></xsl:if>
    <xsl:if test="$pips-read"><xsl:text>
function countPips() {
  const board = boardNow();
  for (const </xsl:text><xsl:value-of select="concat($player, ' of ', $players, ') ', $player, '.pips = pipsOf(board, ', $player, '.owns);&#10;}&#10;')" /></xsl:if>
  </xsl:template>

  <!-- how far they are, and whether any can go -->
  <xsl:variable name="routed-tests" select="//condition[@class = $sided/@class][@variable = 'along'][$routed]" />
  <xsl:variable name="routed-moves" select="//condition[@class = $sided/@class][@variable = 'moves'][@total = 'sum'][$routed]" />
  <xsl:template match="condition/@variable[. = 'along' or . = 'moves' and ../@total = 'sum'][../@class][//moves/route]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not(../@class = $sided/@class)">of what goes along no route</xsl:when>
      <xsl:when test=". = 'along' and not(../@total = 'lowest' or ../@total = 'highest')">of each of them</xsl:when>
      <xsl:when test=". = 'moves' and not(../equal = 0)">of how many can go</xsl:when>
      <xsl:when test=". = 'moves' and not(../parent::condition[@variable = 'turn'][equal = 1][@object = $turn-takers/member[owns/@class = current()/../@class]/@name])">of a side that has not the turn, maybe</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition/@total[//moves/route][../@class][../@variable = 'along' or ../@variable = 'moves']" mode="knows" priority="4" />
  <xsl:template match="condition[@variable = 'along'][@total][@class]" mode="test" priority="4">
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:value-of select="concat(substring('hindmost', 1, 8 * (@total = 'lowest')), substring('foremost', 1, 8 * (@total = 'highest')), '(', $quote, @class, $quote, ') ')" />
    <xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'moves'][@total = 'sum'][@class][equal = 0][//moves/route]" mode="test" priority="4">!movesOnTurn().length</xsl:template>

  <!-- What the computer goes by: how much nearer it is to the end, the cells it holds
       and its lone pieces. -->
  <xsl:template match="strategy/race" mode="measure">
    <xsl:text>
// How many cells fewer a side has to go than the other.
function raceOf(board, side) {
  return pipsOf(board, otherSide(side)) - pipsOf(board, side);
}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/points" mode="measure">
    <xsl:text>
// The cells a side keeps shut, with two pieces or more: those of its last six count twice.
function pointsOf(board, side) {
  return board[side].reduce((sum, many, place) =&gt;
    many &lt; 2 || place === 0 || place === lastPlace ? sum : sum + (place &gt;= lastPlace - 6 ? 2 : 1), 0);
}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/risk" mode="measure">
    <xsl:text>
// How many of the 36 ways two dice fall come to a number of steps, by one of them, by both
// or by a double.
const waysToThrow = [0, 11, 12, 14, 15, 15, 17, 6, 6, 5, 3, 2, 3, 0, 0, 1, 1, 0, 1, 0, 1, 0, 0, 0, 1];

// What a side may lose: each piece that stands alone, by how likely the other hits it and
// how far it has come.
function riskOf(board, side) {
  const theirs = board[otherSide(side)];
  let risk = 0;
  board[side].forEach((many, place) =&gt; {
    const there = facing[side][place];
    if (many !== 1 || place === 0 || there &lt; 0) return;
    let ways = 0;
    for (let from = 0; from &lt; there; ++from) if (theirs[from]) ways += waysToThrow[there - from] ?? 0;
    risk += Math.min(ways, 36) / 36 * (place + 8);
  });
  return risk;
}
</xsl:text>
  </xsl:template>

  <!-- The picker (pieces.xsl), of what goes along a route. -->
  <xsl:template name="route-picking">
    <xsl:variable name="dice"><xsl:apply-templates select="$race-dice" mode="called" /></xsl:variable>
    <xsl:variable name="used"><xsl:apply-templates select="$race-used" mode="called" /></xsl:variable>
    <xsl:text>
// Takes up a piece in the cell it is at, of the one whose turn it is, if that can go
// anywhere. Whether it could.
function pick(picker) {
  const piece = </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat().find(each =&gt; cellOf(each) === cellOf(picker));
  if (!piece || !movesFrom(piece).length) return false;
  picker.holds = piece;
  return true;
}

function movesFrom(piece) {
  return piece.kind !== onTurn().owns ? [] : movesOnTurn().filter(({ from }) =&gt; from === placeOf(piece));
}

// Puts the piece held where it is, sending one it hits back to where that starts, and the
// die is played. Whether it might.
function place(picker) {
  const { holds } = picker;
  if (!holds) return false;
  const move = movesFrom(holds).find(({ to }) =&gt; routes[holds.kind][to] === cellOf(picker));
  if (!move) return false;
  const met = </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat().find(each =&gt; each.kind !== holds.kind &amp;&amp; cellOf(each) === cellOf(picker));
  if (met) putOnBoard(met, </xsl:text><xsl:value-of select="$board-name" /><xsl:text>, routes[met.kind][0]);
  putOnBoard(holds, </xsl:text><xsl:value-of select="$board-name" /><xsl:text>, cellOf(picker));
  const played = </xsl:text><xsl:value-of select="$dice" /><xsl:text>.has.find(({ worth }) =&gt; worth === move.die);
  </xsl:text><xsl:value-of select="$dice" /><xsl:text>.has.splice(</xsl:text><xsl:value-of select="$dice" /><xsl:text>.has.indexOf(played), 1);
  layOut(</xsl:text><xsl:value-of select="$dice" /><xsl:text>);
  lay([played], </xsl:text><xsl:value-of select="$used" /><xsl:text>);
  letGo(picker);
  return true;
}

// Puts the piece held back. Whether it held one.
function drop(picker) {
  if (!picker.holds) return false;
  letGo(picker);
  return true;
}

function letGo(picker) {
  picker.holds = undefined;
}
</xsl:text>
  </xsl:template>

  <!-- The computer: every way to play its dice, and what the board is worth then. -->
  <xsl:template name="route-thinking">
    <xsl:variable name="it"><xsl:apply-templates select="$cursor" mode="called" /></xsl:variable>
    <xsl:apply-templates select="$strategy/*" mode="measure" />
    <xsl:text>
// What the board is worth to a side that has played its dice.
function worthOf(board, side) {
  return </xsl:text><xsl:apply-templates select="$strategy" mode="worth" /><xsl:text>;
}

// The first move of the best way to play all the dice, if there is any.
function bestMove(board, side, dice) {
  const seen = new Set(); // one way after another comes to the same
  let best = { worth: -Infinity };
  function playOn(board, dice, first) {
    const key = JSON.stringify([board, dice]);
    if (seen.has(key)) return;
    seen.add(key);
    const moves = movesOf(board, side, dice);
    if (!moves.length) {
      const worth = worthOf(board, side);
      if (worth &gt; best.worth) best = { worth, first };
    }
    for (const move of moves) playOn(move.next, move.left, first ?? move);
  }
  playOn(board, dice);
  return best.first;
}

// Whether the computer has a move to think of.
function computerThinks() {
  return current() === </xsl:text><xsl:apply-templates select="$thinks[1]/ancestor::state" mode="called" /><xsl:text> &amp;&amp; people &lt; </xsl:text><xsl:value-of select="$thinks[1]/ancestor::computer/@seat" /><xsl:text>
    &amp;&amp; (</xsl:text>
    <xsl:for-each select="$thinks">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:apply-templates select=".." mode="test" />
    </xsl:for-each>
    <xsl:text>);
}

// The cells it is to press at, and how long until it does more.
let plan;

function computerPlays(seconds) {
</xsl:text>
    <xsl:if test="$route-holds">  holdKeys();&#10;</xsl:if>
    <xsl:text>  if (!computerThinks()) {
    plan = undefined;
    return;
  }
  plan ??= { wait: </xsl:text><xsl:value-of select="0.7" /><xsl:text> - seconds };
  plan.wait -= seconds;
  if (plan.wait &gt; 1e-4) return;
  plan.wait = 0.15;
  plan.way ??= wayToPress(onTurn().owns);
  if (!plan.way.length) { // it has pressed, and it is still its turn
    plan = undefined;
    return;
  }
  const [across, down] = wayTo(plan.way[0]);
  if (across || down) {
    putInCell(</xsl:text><xsl:value-of select="concat($it, ', ')" /><xsl:apply-templates select="$cursor/.." mode="called" /><xsl:value-of select="concat(', ', $it, '.column + across, ', $it, '.row + down)')" /><xsl:text>;
    if (!wayTo(plan.way[0]).some(Boolean)) plan.wait = 0.35;
    return;
  }
  plan.way.shift();
  current().press('</xsl:text><xsl:apply-templates select="$thinks[1]/@button" mode="key-code" /><xsl:text>');
}

// Where its move goes from and to; with none it presses where it is, to roll or to pass.
function wayToPress(side) {
  const move = bestMove(boardNow(), side, diceNow());
  return move ? [routes[side][move.from], routes[side][move.to]] : [cellOf(</xsl:text><xsl:value-of select="$it" /><xsl:text>)];
}

// The next step to a cell: across first, then up or down.
function wayTo(cell) {
  const across = Math.sign(cell % boardColumns + 1 - </xsl:text><xsl:value-of select="$it" /><xsl:text>.column);
  return [across, across ? 0 : Math.sign(Math.floor(cell / boardColumns) + 1 - </xsl:text><xsl:value-of select="$it" /><xsl:text>.row)];
}
</xsl:text>
    <xsl:if test="$route-holds">
      <xsl:text>
// The keys the computer holds, chosen again each frame.
let holding = new Set();

function hold(key) {
  holding.add(key);
}

function holdKeys() {
  const before = holding;
  holding = new Set();
  current().computer?.();
  for (const key of holding) if (!before.has(key)) current().press(key);
}
</xsl:text>
      <xsl:for-each select="$playing[condition/hold]/..">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'computer'" /></xsl:apply-templates><xsl:text>() {&#10;</xsl:text>
        <xsl:value-of select="concat('  if (people &gt;= ', computer/@seat, ') return;&#10;')" />
        <xsl:apply-templates select="computer/condition[hold]" mode="plays" />
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>
  <xsl:variable name="route-holds" select="$routed and $playing/condition/hold" />
  <!-- redside.turn && people < 1: it has the turn, and nobody has that one's seat -->
  <xsl:template match="condition[@variable = 'turn'][@object][substring-after(above, '.') = 'person']" mode="test" priority="4">
    <xsl:apply-templates select="$turn-takers/member[@name = current()/@object]" mode="called" />
    <xsl:value-of select="concat('.turn &amp;&amp; people &lt; ', count($turn-takers/member[@name = substring-before(current()/above, '.')]/preceding-sibling::member) + 1)" />
  </xsl:template>

  <!-- Things in a tall cell lie one after another. -->
  <xsl:template name="tall-cells">
    <xsl:if test="$tall">
      <xsl:text>
// Things that share a tall cell lie in it one after another, from the edge of the map it
// is nearer to: closer together when there are more than fit.
function pileUp(map) {
  const tile = map.tileHeight / map.tall;
  const piles = new Map();
  for (const thing of map.things.flat()) {
    const cell = `${thing.column} ${thing.row}`;
    if (!piles.has(cell)) piles.set(cell, []);
    piles.get(cell).push(thing);
  }
  for (const pile of piles.values()) {
    const apart = Math.min(tile, (map.tileHeight - tile) / (pile.length - 1));
    pile.forEach((thing, i) =&gt; {
      const from = i * apart + (tile - thing.height) / 2;
      const room = map.tileHeight - thing.height;
      const upwards = thing.row &gt; (map.rows.length / map.tall + 1) / 2;
      thing.y = map.y + (thing.row - 1) * map.tileHeight + Math.max(0, Math.min(upwards ? room - from : from, room));
    });
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>

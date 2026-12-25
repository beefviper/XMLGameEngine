<?xml version="1.0" encoding="UTF-8"?>
<!-- pieces.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A board (boards.xsl) whose pieces are picked up and placed. How each kind goes is a
     table, kinds, out of its <moves>; a cell of the board holds the name of a kind:
     'red', or with several looks 'red king'. What moves them is a picker: an object on
     a map over the board whose actions <pick />, <place /> and <drop />.

       goesFrom(board, cell)       where a piece can go in one go
       canGo(board, cell)          the same by the rules of all: a jump that must be made
       movesOf(board, side)        every move, runs of jumps to their end -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="goings" select="$sided/moves/*[self::step or self::jump or self::leap or self::slide]" />
  <xsl:variable name="moved" select="boolean($goings)" />
  <xsl:variable name="picker" select="$maps/object[actions//pick[not(@class)]]" />
  <xsl:variable name="forced" select="boolean($sided/moves/forced)" />
  <xsl:variable name="promotes" select="$sided/moves/promote" />
  <xsl:variable name="runs" select="boolean($goings/self::jump)" />
  <xsl:variable name="leaps" select="boolean($goings/self::leap)" />
  <!-- the class whose cells a side goes to, by what it is <toward> -->
  <xsl:variable name="towards" select="$sided/moves/toward" />
  <xsl:variable name="goal-pieces" select="$maps/group[@class = $towards/@class]" />

  <xsl:template match="moves/step | moves/jump | moves/leap | moves/slide | moves/forced | moves/promote | moves/toward" mode="knows">
    <xsl:choose>
      <xsl:when test="$rules/fall or $rules/flank or $rules/on">beside pieces that are put</xsl:when>
      <xsl:when test="@class and not(self::toward) and (@class = ancestor::group[1]/@class or not(@class = $sides))">that takes what is not the other side's</xsl:when>
      <xsl:when test="self::jump[not(@class)] or self::slide[not(@class)] or self::leap[@class]">that takes too little, or too much</xsl:when>
      <xsl:when test="self::forced and $sided/moves[not(forced)]">of some pieces only</xsl:when>
      <xsl:when test="self::toward and ($sided[2]/following-sibling::*[moves] or count($goal-pieces) != 2 or $goal-pieces[normalize-space(../tile) != normalize-space($board/tile) or normalize-space(../position) != normalize-space($board/position)])">that is not a corner of the board for each side</xsl:when>
      <xsl:when test="self::promote and not(row and @sprite = ../../sprite/@name)">into what it is not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="moves/*/@class | moves/*/x | moves/*/y | promote/@sprite | promote/row" mode="knows"><xsl:if test="self::*[string(number(.)) = 'NaN']">worked out</xsl:if></xsl:template>
  <xsl:template match="moves/@sprite" mode="knows"><xsl:if test="not(. = ../../sprite/@name)">of a look it has not</xsl:if></xsl:template>

  <!-- the name of a kind: red, or 'red king' -->
  <xsl:variable name="looked" select="boolean($sided[count(sprite) &gt; 1] or $sided[@class = preceding-sibling::*[moves]/@class])" />
  <xsl:template match="object | group" mode="kind-of-piece">
    <xsl:param name="look" select="sprite[1]/@name" />
    <xsl:value-of select="@class" /><xsl:if test="$looked"><xsl:value-of select="concat(' ', $look)" /></xsl:if>
  </xsl:template>

  <!-- [[-1, 0], [1, 0]] -->
  <xsl:template name="ways-listed">
    <xsl:param name="name" />
    <xsl:param name="list" />
    <xsl:if test="$list">
      <xsl:value-of select="concat('    ', $name, ': [')" />
      <xsl:for-each select="$list"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat('[', number(x), ', ', number(y), ']')" /></xsl:for-each>
      <xsl:text>],&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="moves" mode="kind">
    <xsl:param name="look" select="@sprite" />
    <xsl:variable name="name"><xsl:apply-templates select=".." mode="kind-of-piece"><xsl:with-param name="look" select="$look" /></xsl:apply-templates></xsl:variable>
    <xsl:value-of select="concat('  ', substring($quote, 1, $looked), $name, substring($quote, 1, $looked), ': {&#10;    side: ', $quote, ../@class, $quote, ',&#10;')" />
    <xsl:for-each select="$strategy/worth[@sprite = $look]"><xsl:value-of select="concat('    worth: ', number(.), ',&#10;')" /></xsl:for-each>
    <xsl:call-template name="ways-listed"><xsl:with-param name="name" select="'steps'" /><xsl:with-param name="list" select="step[not(@class)]" /></xsl:call-template>
    <xsl:call-template name="ways-listed"><xsl:with-param name="name" select="'takes'" /><xsl:with-param name="list" select="step[@class]" /></xsl:call-template>
    <xsl:call-template name="ways-listed"><xsl:with-param name="name" select="'slides'" /><xsl:with-param name="list" select="slide" /></xsl:call-template>
    <xsl:call-template name="ways-listed"><xsl:with-param name="name" select="'jumps'" /><xsl:with-param name="list" select="jump" /></xsl:call-template>
    <xsl:call-template name="ways-listed"><xsl:with-param name="name" select="'leaps'" /><xsl:with-param name="list" select="leap" /></xsl:call-template>
    <xsl:for-each select="fly"><xsl:value-of select="concat('    flies: ', number(atmost), ', // anywhere, when no more are left&#10;')" /></xsl:for-each>
    <xsl:for-each select="promote"><xsl:value-of select="concat('    crown: { row: ', number(row), ', look: ', $quote, @sprite, $quote, ' },&#10;')" /></xsl:for-each>
    <xsl:text>  },&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="pieces">
    <xsl:if test="$moved">
      <xsl:text>
// The kinds of pieces: how far across and down each goes.
const kinds = {
</xsl:text>
      <xsl:for-each select="$sided">
        <xsl:variable name="piece" select="." />
        <xsl:for-each select="moves[@sprite]"><xsl:if test="not($piece/preceding-sibling::*[@class = $piece/@class][moves][sprite/@name = current()/@sprite])"><xsl:apply-templates select="." mode="kind" /></xsl:if></xsl:for-each>
        <!-- the looks that have no <moves> of their own go as the rest say -->
        <xsl:for-each select="sprite[not(@name = $piece/moves/@sprite)]">
          <xsl:if test="not($piece/preceding-sibling::*[@class = $piece/@class][moves][sprite/@name = current()/@name])"><xsl:apply-templates select="$piece/moves[not(@sprite)]" mode="kind"><xsl:with-param name="look" select="@name" /></xsl:apply-templates></xsl:if>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>};
const sideOf = (board, cell) =&gt; kinds[board[cell]]?.side;
</xsl:text>
      <xsl:if test="$towards">
        <xsl:text>
// The cells each side is going to.
const goals = {
</xsl:text>
        <xsl:for-each select="$sided">
          <xsl:variable name="goal" select="$goal-pieces[@class = current()/moves/toward/@class]" />
          <xsl:value-of select="concat('  ', @class, ': cells.filter(cell =&gt; ')" /><xsl:apply-templates select="$goal/.." mode="called" />
          <xsl:value-of select="concat('.rows[Math.floor(cell / boardColumns)][cell % boardColumns] === ', $quote, $goal/@char, $quote, '),&#10;')" />
        </xsl:for-each>
        <xsl:text>};

// Whether a side is there: with every piece, or the cells all full and one of them its own.
function hasArrived(board, side) {
  const goal = goals[side];
  return goal.every(cell =&gt; board[cell]) &amp;&amp; goal.some(cell =&gt; sideOf(board, cell) === side)
    || cells.every(cell =&gt; sideOf(board, cell) !== side || goal.includes(cell));
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// Where the piece in a cell can go in one go</xsl:text><xsl:if test="$runs or $leaps">, or only by jumping</xsl:if>
      <xsl:text>: the cell</xsl:text><xsl:if test="$goings/@class">, and the one where it takes a piece</xsl:if><xsl:text>.
function goesFrom(board, cell</xsl:text><xsl:if test="$runs or $leaps">, jumpsOnly</xsl:if><xsl:text>) {
  const kind = kinds[board[cell]];
  const found = [];
</xsl:text>
      <xsl:if test="$runs or $leaps">
        <xsl:value-of select="concat('  for (const [across, down] of kind.', substring('jumps', 1, 5 * $runs), substring('leaps', 1, 5 * $leaps), ' ?? []) {&#10;')" />
        <xsl:text>    const over = cellFrom(cell, across, down);
    const to = cellFrom(over, across, down);
    if (to === undefined || board[to]) continue;
</xsl:text>
        <xsl:choose>
          <xsl:when test="$runs">    if (board[over] &amp;&amp; sideOf(board, over) !== kind.side) found.push({ to, taken: over, jump: true });&#10;</xsl:when>
          <xsl:otherwise>    if (board[over]) found.push({ to, jump: true });&#10;</xsl:otherwise>
        </xsl:choose>
        <xsl:text>  }
  if (jumpsOnly) return found;
</xsl:text>
      </xsl:if>
      <xsl:if test="$goings/self::step[not(@class)]">
        <xsl:text>  for (const [across, down] of kind.steps ?? []) {
    const to = cellFrom(cell, across, down);
    if (to !== undefined &amp;&amp; !board[to]) found.push({ to });
  }
</xsl:text>
      </xsl:if>
      <xsl:if test="$goings/self::step[@class]">
        <xsl:text>  for (const [across, down] of kind.takes ?? []) {
    const to = cellFrom(cell, across, down);
    if (to === undefined) continue;
    if (!board[to]) found.push({ to });
    else if (sideOf(board, to) !== kind.side) found.push({ to, taken: to });
  }
</xsl:text>
      </xsl:if>
      <xsl:if test="$goings/self::slide">
        <xsl:text>  for (const [across, down] of kind.slides ?? []) {
    let to = cellFrom(cell, across, down);
    for (; to !== undefined &amp;&amp; !board[to]; to = cellFrom(to, across, down)) found.push({ to });
    if (to !== undefined &amp;&amp; sideOf(board, to) !== kind.side) found.push({ to, taken: to });
  }
</xsl:text>
      </xsl:if>
      <xsl:if test="$flies">
        <xsl:text>  if (cells.filter(each =&gt; sideOf(board, each) === kind.side).length &lt;= kind.flies) {
    const near = found.map(({ to }) =&gt; to);
    for (const to of cells) if (!board[to] &amp;&amp; !near.includes(to)) found.push({ to });
  }
</xsl:text>
      </xsl:if>
      <xsl:text>  return found;
}
</xsl:text>
      <xsl:call-template name="takings" />
      <xsl:if test="$forced">
        <xsl:text>
// The same, when a jump that any piece of its side can make must be made.
function canGo(board, cell, jumpsOnly) {
  const side = sideOf(board, cell);
  const mustJump = jumpsOnly || cells.some(each =&gt; sideOf(board, each) === side &amp;&amp; goesFrom(board, each, true).length);
  return goesFrom(board, cell, mustJump);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$promotes">
        <xsl:text>
// What a piece becomes in a cell, if that is where it is crowned.
function crowned(board, cell) {
  const { crown } = kinds[board[cell]];
  return crown?.row === Math.floor(cell / boardColumns) + 1 ? crown.look : undefined;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$supplies"><xsl:text>
// The same board with something else in a cell: a piece, or nothing.
function withPiece(board, cell, kind) {
  const next = [...board];
  next[cell] = kind;
  next.supply = board.supply;
  return next;
}

// The board once a side has put a piece from its supply there.
function afterPut(board, side, cell) {
  const next = withPiece(board, cell, side);
  next.supply = { ...board.supply, [side]: board.supply[side] - 1 };
  return next;
}
</xsl:text></xsl:if>
      <xsl:text>
// The board once the piece in a cell has gone somewhere.
function after(board, cell, { to</xsl:text><xsl:if test="$goings/@class">, taken</xsl:if><xsl:text> }) {
  const next = [...board];
</xsl:text>
      <xsl:if test="$goings/@class">  if (taken !== undefined) next[taken] = undefined;&#10;</xsl:if>
      <xsl:text>  next[to] = board[cell];
  next[cell] = undefined;
</xsl:text>
      <xsl:if test="$promotes"><xsl:text>  if (crowned(next, to)) next[to] = `${sideOf(next, to)} ${crowned(next, to)}`;&#10;</xsl:text></xsl:if>
      <xsl:if test="$supplies">  next.supply = board.supply;&#10;</xsl:if>
      <xsl:text>  return next;
}

// All a side can do: each move the cells to press at, and the board it leaves.</xsl:text>
      <xsl:if test="$supplies"> It puts
// all its supply before it moves any.</xsl:if>
      <xsl:if test="$forced"> A jump
// that can be made must be.</xsl:if>
      <xsl:text>
function movesOf(board, side) {
</xsl:text>
      <xsl:if test="$supplies">
        <xsl:text>  if (board.supply[side]) {
    const puts = cells.filter(cell =&gt; !board[cell]).map(cell =&gt; ({ way: [cell], next: afterPut(board, side, cell) }));
    return </xsl:text><xsl:value-of select="concat(substring('withTakes(board, side, puts)', 1, 28 * boolean($takings)), substring('puts', 1, 4 * not($takings)))" /><xsl:text>;
  }
</xsl:text>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="$runs or $leaps"><xsl:text>  const jumps = [];&#10;</xsl:text></xsl:when>
        <xsl:when test="$goings/@class"><xsl:text>  const takes = []; // first: often the best&#10;</xsl:text></xsl:when>
      </xsl:choose>
      <xsl:text>  const steps = [];
  for (const cell of cells) {
    if (sideOf(board, cell) !== side) continue;
</xsl:text>
      <xsl:if test="$leaps">    jumps.push(...leapsFrom(board, cell));&#10;</xsl:if>
      <xsl:text>    for (const each of goesFrom(board, cell)) {
</xsl:text>
      <xsl:if test="$leaps">      if (each.jump) continue;&#10;</xsl:if>
      <xsl:text>      const next = after(board, cell, each);
      const way = [cell, each.to];
</xsl:text>
      <xsl:choose>
        <xsl:when test="$runs"><xsl:text>      if (each.jump) jumps.push(...runsFrom(next, each.to, way</xsl:text><xsl:if test="$promotes">, next[each.to] !== board[cell]</xsl:if><xsl:text>));
      else steps.push({ way, next });
</xsl:text></xsl:when>
        <xsl:when test="$goings/@class and not($leaps)"><xsl:text>      (each.taken === undefined ? steps : takes).push({ way, next });&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>      steps.push({ way, next });&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    }
  }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$forced">  return jumps.length ? jumps : steps;&#10;</xsl:when>
        <xsl:when test="$runs or $leaps">  return [...jumps, ...steps];&#10;</xsl:when>
        <xsl:when test="$goings/@class">  return [...takes, ...steps];&#10;</xsl:when>
        <xsl:when test="$takings">  return withTakes(board, side, steps);&#10;</xsl:when>
        <xsl:otherwise>  return steps;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$runs">
        <xsl:text>
// The ways a run of jumps can go on, each to its end: while the piece can jump it must</xsl:text><xsl:if test="$promotes">,
// but one crowned stops there</xsl:if><xsl:text>.
function runsFrom(board, cell, way</xsl:text><xsl:if test="$promotes">, stops</xsl:if><xsl:text>) {
  const on = </xsl:text><xsl:if test="$promotes">stops ? [] : </xsl:if><xsl:text>goesFrom(board, cell, true);
  if (!on.length) return [{ way, next: board }];
  return on.flatMap(each =&gt; {
    const next = after(board, cell, each);
    return runsFrom(next, each.to, [...way, each.to]</xsl:text><xsl:if test="$promotes">, next[each.to] !== board[cell]</xsl:if><xsl:text>);
  });
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$leaps">
        <xsl:text>
// Every cell a run of jumps comes to, none twice. It can stop at any: by a press where
// the piece is, so the last cell is there twice.
function leapsFrom(board, cell) {
  const reached = [{ way: [cell], next: board }];
  for (const { way, next } of reached) { // it grows meanwhile
    const from = way[way.length - 1];
    for (const each of goesFrom(next, from, true)) {
      if (reached.some(({ way }) =&gt; way[way.length - 1] === each.to)) continue;
      reached.push({ way: [...way, each.to], next: after(next, from, each) });
    }
  }
  return reached.slice(1).map(({ way, next }) =&gt; ({ way: [...way, way[way.length - 1]], next }));
}
</xsl:text>
      </xsl:if>
    </xsl:if>
    <xsl:call-template name="positions" />
  </xsl:template>

  <!-- How often a position has been there, and how long no piece was put or taken: the
       players' live numbers repeats and quiet. -->
  <xsl:variable name="counts-repeats" select="boolean(//condition[@variable = 'repeats'][@object = $turn-takers/member/@name])" />
  <xsl:variable name="counts-quiet" select="boolean(//condition[@variable = 'quiet'][@object = $turn-takers/member/@name])" />
  <xsl:template name="positions">
    <xsl:if test="$board and ($counts-repeats or $counts-quiet)">
      <xsl:text>&#10;</xsl:text>
      <xsl:if test="$counts-repeats"><xsl:text>// How often each position has been there, with whose turn it was, and the one now.
let positions = {};
let repeats = 0;
</xsl:text></xsl:if>
      <xsl:if test="$counts-quiet"><xsl:text>// For how many turns the pieces have been as many as now.
let quiet = 0;
let piecesThen;
</xsl:text></xsl:if>
      <xsl:text>
function notePosition() {
  const board = boardNow();
</xsl:text>
      <xsl:if test="$counts-repeats"><xsl:text>  const position = [onTurn().owns, ...cells.map(cell =&gt; board[cell])].join();
  repeats = positions[position] = (positions[position] ?? 0) + 1;
</xsl:text></xsl:if>
      <xsl:if test="$counts-quiet"><xsl:text>  const pieces = board.filter(Boolean).length;
  quiet = pieces === (piecesThen ?? pieces) ? quiet + 1 : 0;
  piecesThen = pieces;
</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="positions-again">
    <xsl:if test="$counts-repeats"><xsl:text>  positions = {};&#10;  repeats = 0;&#10;</xsl:text></xsl:if>
    <xsl:if test="$counts-quiet"><xsl:text>  quiet = 0;&#10;  piecesThen = undefined;&#10;</xsl:text></xsl:if>
    <xsl:call-template name="supplies-again" />
    <xsl:if test="$takings"><xsl:text>  </xsl:text><xsl:apply-templates select="$picker" mode="called" /><xsl:text>.taking = false;&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$picker[$moved]"><xsl:text>  letGo(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <!-- In conditions: repeats >= 3; and of a side going somewhere, how many are there and
       how many of the cells are covered. -->
  <xsl:template match="condition[@variable = 'repeats' or @variable = 'quiet'][@object = /game/states/state/objects/group[turns]/member/@name]" mode="test" priority="3">
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:value-of select="concat(@variable, ' ')" /><xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'covered' or @variable = 'arrived'][@total = 'sum'][@class]" mode="test" priority="3">
    <xsl:variable name="number" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:choose>
      <xsl:when test="@variable = 'covered'"><xsl:value-of select="concat('goals.', $sided[moves/toward/@class = current()/@class]/@class, '.filter(cell =&gt; boardNow()[cell]).length ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('goals.', @class, '.filter(cell =&gt; boardNow()[cell] === ', $quote, @class, $quote, ').length ')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="$number" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="$number" mode="value" />
  </xsl:template>
  <xsl:template match="condition[@total = 'sum']/@total[../@variable = 'covered' or ../@variable = 'arrived']" mode="knows" priority="3"><xsl:if test="not($looked = false() and (../@class = $towards/@class or ../@class = $towards/../../@class))">of what goes nowhere</xsl:if></xsl:template>

  <!-- The picker. -->
  <xsl:template match="map/object/actions/action/pick[not(@class)] | map/object/actions/action/pick[not(@class)]/only | map/object/actions/action/place[not(@* or node())] | map/object/actions/action/drop[not(@* or node())]" mode="knows" priority="6">
    <xsl:choose>
      <xsl:when test="not($moved or $routed) or $routed and only">of what has no moves</xsl:when>
      <xsl:when test="count($picker) != 1 or count(ancestor::object | $picker) != 1">by a second one</xsl:when>
      <xsl:when test="$picker/parent::map[normalize-space(tile) != normalize-space($board/tile) or normalize-space(position) != normalize-space($board/position)]">on a map laid in another place</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map/object/actions/action/pick[not(@class)]" mode="asked" priority="6"><xsl:param name="it" /><xsl:value-of select="concat('pick', substring('Only', 1, 4 * boolean(only)), '(', $it, ')')" /></xsl:template>
  <xsl:template match="map/object/actions/action/place" mode="asked" priority="6"><xsl:param name="it" /><xsl:value-of select="concat('place(', $it, ')')" /></xsl:template>
  <xsl:template match="map/object/actions/action/drop" mode="asked" priority="6"><xsl:param name="it" /><xsl:value-of select="concat('drop(', $it, ')')" /></xsl:template>

  <xsl:variable name="run" select="$runs or $leaps" />
  <xsl:variable name="can-go"><xsl:choose><xsl:when test="$forced">canGo</xsl:when><xsl:otherwise>goesFrom</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:template name="picking">
    <xsl:if test="$routed and $picker"><xsl:call-template name="route-picking" /></xsl:if>
    <xsl:if test="$moved and $picker">
      <xsl:text>
// Takes up the piece in the cell it is at, of the one whose turn it is, if that can go
// anywhere. Whether it could.
function pick(picker) {
</xsl:text>
      <xsl:if test="$run">  if (picker.onRun) return false;&#10;</xsl:if>
      <xsl:if test="$supplies or $takings"><xsl:value-of select="concat('  if (', substring('picker.taking', 1, 13 * boolean($takings)), substring(' || ', 1, 4 * boolean($supplies and $takings)), substring('onTurn().supply', 1, 15 * boolean($supplies)), ') return false;&#10;')" /></xsl:if>
      <xsl:text>  const piece = </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat().find(each =&gt; cellOf(each) === cellOf(picker));
  if (!piece || !canMove(piece)) return false;
  picker.holds = piece;
  return true;
}
</xsl:text>
      <xsl:if test="$picker//pick/only">
        <xsl:text>
// The same with the only one that can, wherever that is.
function pickOnly(picker) {
  if (picker.onRun) return false;
  const can = </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat().filter(canMove);
  if (can.length !== 1 || picker.holds === can[0]) return false;
  picker.holds = can[0];
  return true;
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// Whether it is the turn of a piece, and it can go anywhere.
function canMove(piece) {
  const board = boardNow();
  const cell = cellOf(piece);
  return sideOf(board, cell) === onTurn().owns &amp;&amp; </xsl:text><xsl:value-of select="$can-go" /><xsl:text>(board, cell).length &gt; 0;
}

// Puts the piece held where it is</xsl:text><xsl:if test="$goings/@class">, taking what that takes</xsl:if><xsl:text>. Whether it might</xsl:text><xsl:if test="$run">, and the
// move is over</xsl:if>
      <xsl:choose>
        <xsl:when test="$runs">: a jump that another can follow is not</xsl:when>
        <xsl:when test="$leaps">: after a jump another may follow, until it is put where the piece stands</xsl:when>
      </xsl:choose>
      <xsl:text>.
function place(picker) {
  const { holds } = picker;
  if (!holds) return false;
  const board = boardNow();
  const [from, to] = [cellOf(holds), cellOf(picker)];
</xsl:text>
      <xsl:if test="$leaps">
        <xsl:text>  if (picker.onRun &amp;&amp; to === from) {
    letGo(picker);
    return true;
  }
  if (picker.onRun &amp;&amp; to === picker.from) return false; // never back where it began
</xsl:text>
      </xsl:if>
      <xsl:value-of select="concat('  const move = ', $can-go, '(board, from', substring(', picker.onRun', 1, 14 * $run), ').find(each =&gt; each.to === to);&#10;')" />
      <xsl:text>  if (!move) return false;
</xsl:text>
      <xsl:if test="$run and ($leaps or $marks/self::last)">  if (!picker.onRun) picker.from = from;&#10;</xsl:if>
      <xsl:if test="$goings/@class">  if (move.taken !== undefined) takeOff(move.taken);&#10;</xsl:if>
      <xsl:value-of select="concat('  putOnBoard(holds, ', $board-name, ', to);&#10;')" />
      <xsl:if test="$promotes"><xsl:text>  const look = crowned(boardNow(), to);
  if (look) </xsl:text><xsl:choose><xsl:when test="$resized or $animations or $look-timed">become(holds, look);</xsl:when><xsl:otherwise>holds.look = look;</xsl:otherwise></xsl:choose><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:if test="$marks/self::last"><xsl:value-of select="concat('  lastMove = [', substring('picker.', 1, 7 * $run), 'from, to];&#10;')" /></xsl:if>
      <xsl:if test="$takings">  picker.taking = inLine(boardNow(), to);&#10;</xsl:if>
      <xsl:if test="$run">
        <xsl:text>  picker.onRun = Boolean(move.jump </xsl:text><xsl:if test="$promotes">&amp;&amp; !look </xsl:if><xsl:text>&amp;&amp; goesFrom(boardNow(), to, true).length);
  if (picker.onRun) return false;
</xsl:text>
      </xsl:if>
      <xsl:text>  letGo(picker);
  return true;
}

// Puts the piece held back</xsl:text><xsl:if test="$run">, unless it has jumped already</xsl:if><xsl:text>. Whether it held one.
function drop(picker) {
  if (!picker.holds</xsl:text><xsl:if test="$run"> || picker.onRun</xsl:if><xsl:text>) return false;
  letGo(picker);
  return true;
}

function letGo(picker) {
  picker.holds = undefined;
</xsl:text>
      <xsl:if test="$run">  picker.onRun = false;&#10;</xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>

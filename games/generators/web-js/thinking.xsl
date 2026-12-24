<?xml version="1.0" encoding="UTF-8"?>
<!-- thinking.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A computer that looks ahead on a board (boards.xsl): <think object="cursor"
     button="space" computer="blue" />. It plays for whoever's turn it is and nobody is:
     weighs every move by playing on a few moves deep, what is there then being worth
     what its <strategy> says, then takes the cursor there and presses. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="thinks" select="$playing//think[@object]" />
  <xsl:variable name="cursor" select="$maps/object[@name = $thinks/@object]" />
  <xsl:variable name="skilled" select="/game/computers/computer[@name = $thinks/@computer or @name = //objects/object[@name = $thinks/@by]/sprite/@name]" />
  <!-- what they value: that of one made from another is the other's -->
  <xsl:variable name="strategy" select="($skilled/strategy | /game/computers/computer[@name = $skilled/@from]/strategy)[1]" />

  <xsl:template match="state/computer//condition/think[@object]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($board and $in-turn and $cursor)">of no board, or of keys that are not everybody's</xsl:when>
      <xsl:when test="$thinks[@object != current()/@object or @button != current()/@button or string(@computer) != string(current()/@computer) or string(@by) != string(current()/@by)]">as another is not</xsl:when>
      <xsl:when test="not(../../self::computer) or $sides[not(../../@name = $thinks/../@object)] or ../@variable != 'turn' or not(../equal = 1 or ../above = concat(../@object, '.person'))">at some times only</xsl:when>
      <xsl:when test="not($strategy)">of its own mind</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="think/@object | condition/think/@button" mode="knows" />
  <xsl:template match="computers/computer/@from" mode="knows" priority="2"><xsl:if test="not(($thinking or $thinks) and /game/computers/computer[@name = current()][not(@from)])">of one made from another</xsl:if></xsl:template>
  <xsl:template match="computer/strategy | computer/lookahead | computer/manner" mode="looks-ahead">
    <xsl:choose>
      <xsl:when test="not(../lookahead/depth or /game/computers/computer[@name = current()/../@from]/lookahead/depth)">with no depth</xsl:when>
      <xsl:when test="self::strategy and ../@name != $strategy/../@name">of a second one</xsl:when>
      <xsl:when test="self::strategy/*[not(self::lines or self::pieces or self::mobility or self::corners)]"><xsl:value-of select="concat('of ', name(*[not(self::lines or self::pieces or self::mobility or self::corners)][1]))" /></xsl:when>
      <xsl:when test="self::manner[*[not(self::slip)]][pause != 0.7 or pace != 0.15 or beat != 0.35 or not(pause and pace and beat)]">at a pace of its own</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- computers[options.look].ahead, or with one computer movesAhead -->
  <xsl:variable name="skill"><xsl:text>computers[</xsl:text><xsl:apply-templates select="$objects[@name = $thinks/@by]" mode="called" /><xsl:text>.look]</xsl:text></xsl:variable>
  <xsl:variable name="slips" select="boolean($skilled/manner/slip)" />
  <xsl:template match="computer" mode="depth"><xsl:value-of select="number((lookahead/depth | /game/computers/computer[@name = current()[not(lookahead/depth)]/@from]/lookahead/depth)[1])" /></xsl:template>

  <!-- what a board is worth: linesOf(board, side) + 2 * … -->
  <xsl:template match="strategy" mode="worth">
    <xsl:for-each select="*">
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:if test="number(.) != 1"><xsl:value-of select="concat(number(.), ' * ')" /></xsl:if>
      <xsl:value-of select="concat(name(), 'Of(board, side)')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="thinking">
    <xsl:if test="$thinks">
      <xsl:choose>
        <xsl:when test="$thinks/@by">
          <xsl:text>
// How well the computer plays: the moves it looks ahead</xsl:text><xsl:if test="$slips">, and how often it takes one
// next to the best</xsl:if><xsl:text>.
const computers = {
</xsl:text>
          <xsl:for-each select="$skilled">
            <xsl:value-of select="concat('  ', @name, ': { ahead: ')" /><xsl:apply-templates select="." mode="depth" />
            <xsl:for-each select="manner/slip"><xsl:value-of select="concat(', slips: ', number(.))" /></xsl:for-each>
            <xsl:text> },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>};&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>&#10;// The moves the computer looks ahead.&#10;const movesAhead = </xsl:text><xsl:apply-templates select="$skilled[1]" mode="depth" /><xsl:text>;&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>const won = 1e6; // more than any board is worth
</xsl:text>
      <xsl:apply-templates select="$strategy/*" mode="measure" />
      <xsl:if test="$strategy/*[2] or $strategy/* != 1">
        <xsl:text>
// What the board is worth to that side.
function worthOf(board, side) {
  return </xsl:text><xsl:apply-templates select="$strategy" mode="worth" /><xsl:text>;
}
</xsl:text>
      </xsl:if>
      <xsl:variable name="worth"><xsl:choose><xsl:when test="$strategy/*[2] or $strategy/* != 1">worthOf(board, side)</xsl:when><xsl:otherwise><xsl:apply-templates select="$strategy" mode="worth" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="ends"><xsl:call-template name="has-won"><xsl:with-param name="board" select="'next'" /></xsl:call-template></xsl:variable>
      <xsl:text>
// How good it is for a side to have the turn, if both do their best for so many moves
// more. Below atLeast nobody cares how bad it is; from atMost on the other side does
// not let it come to this.
function valueOf(board, side, ahead, atLeast, atMost) {
  const moves = movesOf(board, side);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$rules/flank">
          <xsl:text>  if (!moves.length) { // it passes; if nobody can go on, the one better off has won
    const worth = </xsl:text><xsl:value-of select="$worth" /><xsl:text>;
    if (!movesOf(board, otherSide(side)).length) return Math.sign(worth) * (won + ahead) + worth;
    return ahead ? -valueOf(board, otherSide(side), ahead - 1, -atMost, -atLeast) : worth;
  }
</xsl:text>
        </xsl:when>
        <xsl:otherwise>  if (!moves.length) return 0; // all is full: a draw&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>  if (!ahead) return </xsl:text><xsl:value-of select="$worth" /><xsl:text>;
  for (const move of moves) {
    atLeast = Math.max(atLeast, valueAfter(board, side, move, ahead, atLeast, atMost));
    if (atLeast &gt;= atMost) break;
  }
  return atLeast;
}

function valueAfter(board, side, move, ahead, atLeast, atMost) {
  const next = after(board, side, move);
</xsl:text><xsl:if test="$ends != ''">  if (<xsl:value-of select="$ends" />) return won + ahead; // the sooner the better&#10;</xsl:if><xsl:text>  return -valueOf(next, otherSide(side), ahead - 1, -atMost, -atLeast);
}
</xsl:text>
      <xsl:text>
// What the computer is about, while it has the turn: the moves it has still to weigh and
// those it has, then the cells it is to press at, and how long until it does more.
let plan;

function computerPlays(seconds) {
  if (current() !== </xsl:text><xsl:apply-templates select="$thinks[1]/ancestor::state" mode="called" /><xsl:text> || </xsl:text><xsl:value-of select="$players" /><xsl:text>.indexOf(onTurn()) &lt; people) {
    plan = undefined;
    return;
  }</xsl:text><xsl:text>
  plan ??= { board: boardNow(), side: onTurn().owns, wait: 0.7 - seconds, weighed: [] };
  plan.unweighed ??= movesOf(plan.board, plan.side);
  plan.wait -= seconds;
  weighMoves();
  if (plan.unweighed.length || plan.wait &gt; 1e-4) return;
  plan.wait = 0.15;
  plan.way ??= bestMove();
  if (!plan.way.length) { // it has pressed, and it is still its turn
    plan = undefined;
    return;
  }
  const [across, down] = wayTo(plan.way[0]);
  if (across || down) {
    putInCell(</xsl:text><xsl:apply-templates select="$cursor" mode="called" /><xsl:text>, </xsl:text><xsl:apply-templates select="$cursor/.." mode="called" /><xsl:text>, </xsl:text><xsl:apply-templates select="$cursor" mode="called" /><xsl:text>.column + across, </xsl:text><xsl:apply-templates select="$cursor" mode="called" /><xsl:text>.row + down);
    if (!wayTo(plan.way[0]).some(Boolean)) plan.wait = 0.35;
    return;
  }
  plan.way.shift();
  current().press('</xsl:text><xsl:apply-templates select="$thinks[1]/@button" mode="key-code" /><xsl:text>');
}

// The next step to a cell: across first</xsl:text><xsl:if test="not($rules/fall)">, then up or down</xsl:if><xsl:if test="$rules/fall">, and no other</xsl:if><xsl:text>.
function wayTo(cell) {
  const across = Math.sign(cell % boardColumns + 1 - </xsl:text><xsl:apply-templates select="$cursor" mode="called" /><xsl:text>.column);
  return [across, </xsl:text><xsl:choose><xsl:when test="$rules/fall">0</xsl:when><xsl:otherwise>across ? 0 : Math.sign(Math.floor(cell / boardColumns) + 1 - <xsl:apply-templates select="$cursor" mode="called" />.row)</xsl:otherwise></xsl:choose><xsl:text>];
}

// Weighs one move after another for some milliseconds, so that the page goes on
// drawing meanwhile.
function weighMoves() {
  const { board, side, unweighed, weighed } = plan;
  const start = performance.now();
  while (unweighed.length &amp;&amp; performance.now() - start &lt; 8) {
    const move = unweighed.shift();
</xsl:text>
      <xsl:variable name="ahead"><xsl:choose><xsl:when test="$thinks/@by"><xsl:value-of select="$skill" />.ahead</xsl:when><xsl:otherwise>movesAhead</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:text>    // how much worse than the best a move is matters only to one that slips
    const atLeast = </xsl:text><xsl:if test="$slips"><xsl:value-of select="$skill" />.slips ? -Infinity : </xsl:if><xsl:text>highest(weighed) - 0.5;
    weighed.push({ move, value: valueAfter(board, side, move, </xsl:text><xsl:value-of select="$ahead" /><xsl:text>, atLeast, Infinity) });
  }
}

function highest(weighed) {
  return Math.max(...weighed.map(({ value }) =&gt; value));
}

// One of those that are best</xsl:text><xsl:value-of select="substring(', or now and then of those next to them', 1, 39 * $slips)" /><xsl:text>: the cells to press at.
function bestMove() {
  const best = plan.weighed.filter(({ value }, i, weighed) =&gt; value === highest(weighed));
</xsl:text>
      <xsl:choose>
        <xsl:when test="$slips">
          <xsl:text>  const others = plan.weighed.filter(each =&gt; !best.includes(each));
  const next = others.filter(({ value }) =&gt; value === highest(others));
</xsl:text><xsl:text>  const { slips } = </xsl:text><xsl:value-of select="$skill" /><xsl:text>;
  const from = slips &amp;&amp; next.length &amp;&amp; between(0, 1) &lt; slips ? next : best;
</xsl:text>
        </xsl:when>
        <xsl:otherwise>  const from = best;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>  return from.length ? [from[Math.floor(between(0, from.length))].move] : [];
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="strategy/lines" mode="measure">
    <xsl:text>
// How near a side is to a line, and the other to one: each stretch with pieces of one of
// them only, the more the better.
function linesOf(board, side) {
  let total = 0;
  for (const stretch of stretches) {
    let own = 0;
    let others = 0;
    for (const cell of stretch) {
      if (board[cell] === side) ++own;
      else if (board[cell]) ++others;
    }
    if (!others) total += own * own;
    if (!own) total -= others * others;
  }
  return total;
}
</xsl:text>
  </xsl:template>

  <!-- each of its pieces counts, those of the other side against it -->
  <xsl:template match="strategy/pieces" mode="measure">
    <xsl:text>
// How many more pieces a side has than the other.
function piecesOf(board, side) {
  return board.reduce((sum, kind) =&gt; sum + (!kind ? 0 : kind === side ? 1 : -1), 0);
}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/mobility" mode="measure">
    <xsl:text>
// How many more moves a side has than the other.
function mobilityOf(board, side) {
  return movesOf(board, side).length - movesOf(board, otherSide(side)).length;
}
</xsl:text>
  </xsl:template>
  <xsl:template match="strategy/corners" mode="measure">
    <xsl:text>
// How many more corners a side has than the other.
function cornersOf(board, side) {
  const corners = [0, boardColumns - 1, boardColumns * (boardRows - 1), boardColumns * boardRows - 1];
  return piecesOf(corners.map(cell =&gt; board[cell]), side);
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>

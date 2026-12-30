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

  <!-- when the two sides think by computers of their own; one that names none values its
       pieces and looks four moves ahead -->
  <xsl:variable name="minds" select="$thinks[string(@computer) != string($thinks[1]/@computer)] and not($thinks/@by)" />
  <xsl:variable name="strategies" select="$strategy[not($minds)] | $skilled/strategy[$minds]" />

  <xsl:template match="state/computer//condition/think[@object]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($board and $in-turn and $cursor)">of no board, or of keys that are not everybody's</xsl:when>
      <xsl:when test="$thinks[@object != current()/@object or @button != current()/@button or not($minds) and string(@computer) != string(current()/@computer) or boolean(@by) != boolean(current()/@by)]">as another is not</xsl:when>
      <xsl:when test="$routed"><xsl:if test="@by or not(@computer) or ../*[not(self::think or self::equal or self::above)] or not(ancestor::computer/@seat = $thinks[1]/ancestor::computer/@seat) or ../@total">with something else beside it</xsl:if></xsl:when>
      <xsl:when test="not(../../self::computer) or $sides[not(../../@name = $thinks/../@object)] or ../@variable != 'turn' or not(../equal = 1 or ../above = concat(../@object, '.person'))">at some times only</xsl:when>
      <xsl:when test="not(@computer or @by) and not($moved and $strategy/pieces and not($towards or $board-lines))">of its own mind</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="think/@object | condition/think/@button" mode="knows" />
  <xsl:template match="computers/computer/@from" mode="knows" priority="2"><xsl:if test="not(($thinking or $thinks) and /game/computers/computer[@name = current()][not(@from)])">of one made from another</xsl:if></xsl:template>
  <xsl:template match="computer/strategy | computer/lookahead | computer/manner" mode="looks-ahead">
    <xsl:choose>
      <xsl:when test="$routed"><xsl:if test="not(self::strategy) or *[not(self::race or self::points or self::risk)]">beside a race</xsl:if></xsl:when>
      <xsl:when test="not(../lookahead[depth or games or @method] or /game/computers/computer[@name = current()/../@from]/lookahead[depth or games or @method])">with no depth</xsl:when>
      <xsl:when test="self::strategy and count(. | $strategies) != count($strategies)">of a second one</xsl:when>
      <xsl:when test="self::strategy/*[not(self::lines or self::pieces or self::mobility or self::corners or self::chain[$board-chains] or self::ways[$board-chains] or self::middle or self::claims[$claims] or self::worth[$moved] or self::toward[$towards] or self::hindmost[$towards])]"><xsl:value-of select="concat('of ', name(*[not(self::lines or self::pieces or self::mobility or self::corners or self::chain[$board-chains] or self::ways[$board-chains] or self::middle or self::claims[$claims] or self::worth[$moved] or self::toward[$towards] or self::hindmost[$towards])][1]))" /></xsl:when>
      <xsl:when test="self::manner[*[not(self::slip)]][pause != 0.7 or pace != 0.15 or beat != 0.35 or not(pause and pace and beat)]">at a pace of its own</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- computers[options.look].ahead, or with one computer movesAhead -->
  <xsl:variable name="skill">
    <xsl:text>computers[</xsl:text>
    <xsl:choose>
      <xsl:when test="$thinks[@by != $thinks[1]/@by]">
        <xsl:text>(plan.side === '</xsl:text><xsl:value-of select="$turn-takers/member[@name = $thinks[1]/../@object]/owns/@class" /><xsl:text>' ? </xsl:text>
        <xsl:apply-templates select="$objects[@name = $thinks[1]/@by]" mode="called" /> : <xsl:apply-templates select="$objects[@name = $thinks[2]/@by]" mode="called" /><xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$objects[@name = $thinks/@by]" mode="called" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>.look]</xsl:text>
  </xsl:variable>
  <!-- how each looks ahead: with alphabeta valueOf() leaves out what cannot matter, with
       minimax fullValueOf() leaves nothing out, with playouts each move is played out to
       the end by chance many times (playedOut) -->
  <xsl:key name="computer-named" match="/game/computers/computer" use="@name" />
  <xsl:variable name="full-players" select="$skilled[lookahead/@method = 'minimax' or not(lookahead/@method) and key('computer-named', @from)/lookahead/@method = 'minimax']" />
  <xsl:variable name="chance-players" select="$skilled[lookahead/@method = 'playouts' or not(lookahead/@method) and key('computer-named', @from)/lookahead/@method = 'playouts']" />
  <xsl:variable name="cutting" select="$thinks[not(@by or @computer)] or $skilled[count(. | $full-players | $chance-players) != count($full-players | $chance-players)]" />
  <xsl:template match="computer" mode="how-far">
    <xsl:choose>
      <xsl:when test="count(. | $chance-players) = count($chance-players)">games: <xsl:apply-templates select="." mode="games" /></xsl:when>
      <xsl:otherwise>ahead: <xsl:apply-templates select="." mode="depth" /><xsl:if test="$cutting and count(. | $full-players) = count($full-players)">, all: true</xsl:if></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- the usual number of games, and of moves, as in the engine -->
  <xsl:template match="computer" mode="games">
    <xsl:variable name="said" select="(lookahead/games | key('computer-named', @from)[not(current()/lookahead/games)]/lookahead/games)[1]" />
    <xsl:choose><xsl:when test="$said"><xsl:value-of select="number($said)" /></xsl:when><xsl:otherwise>200</xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:variable name="slips" select="boolean($skilled/manner/slip)" />
  <xsl:template match="computer" mode="depth">
    <xsl:variable name="said" select="(lookahead/depth | key('computer-named', @from)[not(current()/lookahead/depth)]/lookahead/depth)[1]" />
    <xsl:choose><xsl:when test="$said"><xsl:value-of select="number($said)" /></xsl:when><xsl:otherwise>4</xsl:otherwise></xsl:choose>
  </xsl:template>

  <!-- what a board is worth: linesOf(board, side) + 2 * … -->
  <xsl:template match="strategy" mode="worth">
    <xsl:for-each select="*[not(self::worth)]">
      <xsl:choose><xsl:when test="self::risk"> - </xsl:when><xsl:when test="position() &gt; 1"> + </xsl:when></xsl:choose>
      <xsl:if test="number(.) != 1"><xsl:value-of select="concat(number(.), ' * ')" /></xsl:if>
      <xsl:choose><xsl:when test="self::middle">nearMiddle</xsl:when><xsl:otherwise><xsl:value-of select="concat(name(), 'Of')" /></xsl:otherwise></xsl:choose>
      <xsl:text>(board, side)</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="thinking">
    <xsl:if test="$thinks and $routed"><xsl:call-template name="route-thinking" /></xsl:if>
    <xsl:if test="$thinks and not($routed)">
      <xsl:choose>
        <xsl:when test="$thinks/@by">
          <xsl:text>
// How well the computer plays: the moves it looks ahead</xsl:text><xsl:if test="$slips">, and how often it takes one
// next to the best</xsl:if><xsl:text>.
const computers = {
</xsl:text>
          <xsl:for-each select="$skilled">
            <xsl:value-of select="concat('  ', @name, ': { ')" /><xsl:apply-templates select="." mode="how-far" />
            <xsl:for-each select="manner/slip"><xsl:value-of select="concat(', slips: ', number(.))" /></xsl:for-each>
            <xsl:text> },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>};&#10;</xsl:text>
        </xsl:when>
        <xsl:when test="$minds">
          <xsl:text>
// How the computer plays each side: the moves it looks ahead, and what a board is worth
// to one that has the turn.
const minds = {
</xsl:text>
          <xsl:for-each select="$thinks">
            <xsl:variable name="mind" select="/game/computers/computer[@name = current()/@computer]" />
            <xsl:value-of select="concat('  ', $turn-takers/member[@name = current()/../@object]/owns/@class, ': { ')" />
            <xsl:choose>
              <xsl:when test="$mind"><xsl:apply-templates select="$mind" mode="how-far" /><xsl:text>, worth: (board, side) =&gt; </xsl:text><xsl:apply-templates select="$mind/strategy" mode="worth" /></xsl:when>
              <xsl:otherwise>ahead: 4, worth: piecesOf</xsl:otherwise>
            </xsl:choose>
            <xsl:text> },&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>};&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:choose>
            <xsl:when test="$chance-players"><xsl:text>&#10;// The games the computer plays each move out in.&#10;const gamesEach = </xsl:text><xsl:apply-templates select="$skilled[1]" mode="games" /></xsl:when>
            <xsl:otherwise><xsl:text>&#10;// The moves the computer looks ahead.&#10;const movesAhead = </xsl:text><xsl:apply-templates select="$skilled[1]" mode="depth" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>;&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>const won = 1e6; // more than any board is worth
</xsl:text>
      <xsl:apply-templates select="$strategies/*[not(self::worth)][not(name() = name(../../preceding-sibling::computer/strategy[count(. | $strategies) = count($strategies)]/*))]" mode="measure" />
      <xsl:if test="not($minds) and ($strategy/*[not(self::worth)][2] or $strategy/*[not(self::worth)] != 1)">
        <xsl:text>
// What the board is worth to that side.
function worthOf(board, side) {
  return </xsl:text><xsl:apply-templates select="$strategy" mode="worth" /><xsl:text>;
}
</xsl:text>
      </xsl:if>
      <xsl:variable name="worth"><xsl:choose><xsl:when test="$minds">minds[plan.side].worth(board, side)</xsl:when><xsl:when test="$strategy/*[not(self::worth)][2] or $strategy/*[not(self::worth)] != 1">worthOf(board, side)</xsl:when><xsl:otherwise><xsl:apply-templates select="$strategy" mode="worth" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="ends"><xsl:call-template name="has-won"><xsl:with-param name="board" select="'next'" /></xsl:call-template></xsl:variable>
      <xsl:if test="$rules/flank and not($strategies/pieces)">
        <xsl:text>
// How many more pieces a side has than the other.
function piecesOf(board, side) {
  return board.reduce((sum, kind) =&gt; sum + (!kind ? 0 : kind === side ? 1 : -1), 0);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$cutting"><xsl:call-template name="looked-ahead"><xsl:with-param name="worth" select="string($worth)" /><xsl:with-param name="ends" select="string($ends)" /></xsl:call-template></xsl:if>
      <xsl:if test="$full-players"><xsl:call-template name="looked-ahead"><xsl:with-param name="cuts" select="false()" /><xsl:with-param name="worth" select="string($worth)" /><xsl:with-param name="ends" select="string($ends)" /></xsl:call-template></xsl:if>
      <xsl:if test="$chance-players"><xsl:call-template name="playouts"><xsl:with-param name="worth" select="string($worth)" /><xsl:with-param name="ends" select="string($ends)" /></xsl:call-template></xsl:if>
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
  plan.unweighed ??= </xsl:text><xsl:if test="$claims">unlike(plan.board, </xsl:if><xsl:text>movesOf(plan.board, plan.side)</xsl:text><xsl:if test="$claims">)</xsl:if><xsl:text>;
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
</xsl:text>
      <xsl:choose>
        <xsl:when test="$minds">  const skill = minds[side];&#10;</xsl:when>
        <xsl:when test="$thinks/@by"><xsl:value-of select="concat('  const skill = ', $skill, ';&#10;')" /></xsl:when>
      </xsl:choose>
      <xsl:text>  const start = performance.now();
  while (unweighed.length &amp;&amp; performance.now() - start &lt; 8) {
</xsl:text>
      <xsl:variable name="mind"><xsl:if test="$minds or $thinks/@by">skill</xsl:if></xsl:variable>
      <xsl:variable name="ahead"><xsl:choose><xsl:when test="string($mind)"><xsl:value-of select="$mind" />.ahead</xsl:when><xsl:otherwise>movesAhead</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:if test="$chance-players">
        <xsl:text>    // by chance: a game more of the next move
</xsl:text>
        <xsl:if test="string($mind)"><xsl:value-of select="concat('    const { games } = ', $mind, ';&#10;')" /></xsl:if>
        <xsl:variable name="indent" select="substring('  ', 1, 2 * ($cutting or $full-players))" />
        <xsl:if test="$cutting or $full-players">    if (games) {&#10;</xsl:if>
        <xsl:value-of select="concat($indent, '    const move = unweighed[0];&#10;', $indent, '    plan.wins = (plan.wins ?? 0) + wonAfter(board, side, move);&#10;', $indent, '    plan.games = (plan.games ?? 0) + 1;&#10;', $indent, '    if (plan.games &lt; ', substring('gamesEach', 1, 9 * not(string($mind))), substring('games', 1, 5 * boolean(string($mind))), ') continue;&#10;', $indent, '    weighed.push({ move, value: plan.wins });&#10;', $indent, '    plan.wins = plan.games = 0;&#10;', $indent, '    unweighed.shift();&#10;')" />
        <xsl:if test="$cutting or $full-players">      continue;&#10;    }&#10;</xsl:if>
      </xsl:if>
      <xsl:if test="$cutting or $full-players">
        <xsl:text>    const move = unweighed.shift();
</xsl:text>
        <xsl:variable name="full"><xsl:value-of select="concat('fullValueAfter(board, side, move, ', $ahead, ')')" /></xsl:variable>
        <xsl:if test="$full-players and $cutting"><xsl:value-of select="concat('    if (', $mind, '.all) {&#10;      weighed.push({ move, value: ', $full, ' });&#10;      continue;&#10;    }&#10;')" /></xsl:if>
        <xsl:if test="$full-players and not($cutting)"><xsl:value-of select="concat('    weighed.push({ move, value: ', $full, ' });&#10;')" /></xsl:if>
        <xsl:if test="$cutting">
          <xsl:text>    // how much worse than the best a move is matters only to one that slips
    const atLeast = </xsl:text><xsl:if test="$slips">skill.slips ? -Infinity : </xsl:if><xsl:text>highest(weighed) - 0.5;
    weighed.push({ move, value: valueAfter(board, side, move, </xsl:text><xsl:value-of select="$ahead" /><xsl:text>, atLeast, Infinity) });
</xsl:text>
        </xsl:if>
      </xsl:if>
      <xsl:text>  }
}

function highest(weighed) {
  return Math.max(...weighed.map(({ value }) =&gt; value));
}

// One of those that are best</xsl:text><xsl:value-of select="substring(', or now and then of those next to them', 1, 39 * $slips)" /><xsl:text>: the cells to press at.
function bestMove() {
  const best = plan.weighed.filter(({ value }, i, weighed) =&gt; value === highest(weighed));
</xsl:text>
      <xsl:if test="$slips">
          <xsl:text>  const others = plan.weighed.filter(each =&gt; !best.includes(each));
  const next = others.filter(({ value }) =&gt; value === highest(others));
</xsl:text><xsl:text>  const { slips } = </xsl:text><xsl:value-of select="$skill" /><xsl:text>;
  const from = slips &amp;&amp; next.length &amp;&amp; between(0, 1) &lt; slips ? next : best;
</xsl:text>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="$claims">
          <xsl:text>  const moves = </xsl:text><xsl:value-of select="$from" /><xsl:text>.flatMap(({ move }) =&gt; isQuiet(plan.board, move)
    ? movesOf(plan.board, plan.side).filter(each =&gt; isQuiet(plan.board, each)) : [move]);
  return moves.length ? [moves[Math.floor(between(0, moves.length))]] : [];
}
</xsl:text>
        </xsl:when>
        <xsl:when test="$moved"><xsl:text>  return </xsl:text><xsl:value-of select="$from" /><xsl:text>.length ? [...</xsl:text><xsl:value-of select="$from" /><xsl:text>[Math.floor(between(0, </xsl:text><xsl:value-of select="$from" /><xsl:text>.length))].move.way] : [];
}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return </xsl:text><xsl:value-of select="$from" /><xsl:text>.length ? [</xsl:text><xsl:value-of select="$from" /><xsl:text>[Math.floor(between(0, </xsl:text><xsl:value-of select="$from" /><xsl:text>.length))].move] : [];
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text></xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- valueOf() and valueAfter(), or with nothing left out fullValueOf() and fullValueAfter() -->
  <xsl:template name="looked-ahead">
    <xsl:param name="cuts" select="true()" />
    <xsl:param name="worth" />
    <xsl:param name="ends" />
    <xsl:variable name="value" select="concat(substring('value', 1, 5 * $cuts), substring('fullValue', 1, 9 * not($cuts)))" />
    <xsl:variable name="between" select="substring(', atLeast, atMost', 1, 99 * $cuts)" />
    <xsl:variable name="turned" select="substring(', -atMost, -atLeast', 1, 99 * $cuts)" />
    <xsl:variable name="best" select="concat(substring('atLeast', 1, 7 * $cuts), substring('best', 1, 4 * not($cuts)))" />
    <xsl:text>
// How good it is for a side to have the turn, if both do their best for so many moves
// more</xsl:text><xsl:choose>
      <xsl:when test="$cuts">. Below atLeast nobody cares how bad it is; from atMost on the other side does
// not let it come to this.
</xsl:when>
      <xsl:when test="$cutting">, with nothing left out.&#10;</xsl:when>
      <xsl:otherwise>.&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('function ', $value, 'Of(board, side, ahead', $between, ') {&#10;  const moves = ')" /><xsl:if test="$claims">unlike(board, </xsl:if><xsl:text>movesOf(board, side)</xsl:text><xsl:if test="$claims">)</xsl:if><xsl:text>;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$claims">
        <xsl:text>  const worth = </xsl:text><xsl:value-of select="$worth" /><xsl:text>;
  if (!moves.length) return Math.sign(worth) * (won + ahead) + worth; // all is claimed
  if (!ahead) { // whoever has the turn still closes what it can, or stops
    const closes = moves.find(move =&gt; closedBy(board, move).length);
    if (closes === undefined) return worth;
</xsl:text><xsl:value-of select="concat('    return Math.max(worth, ', $value, 'Of(after(board, side, closes), side, 0', substring(', Math.max(atLeast, worth), atMost', 1, 99 * $cuts), '));&#10;  }&#10;')" />
      </xsl:when>
      <xsl:when test="$rules/flank">
        <xsl:text>  if (!moves.length) { // it passes; if nobody can go on, the one with more pieces has won
    const more = piecesOf(board, side);
    if (!movesOf(board, otherSide(side)).length) return Math.sign(more) * (won + ahead) + more;
</xsl:text><xsl:value-of select="concat('    return ahead ? -', $value, 'Of(board, otherSide(side), ahead - 1', $turned, ') : ', $worth, ';&#10;  }&#10;')" />
      </xsl:when>
      <xsl:when test="$moved">  if (!moves.length) return -(won + ahead); // it has lost&#10;</xsl:when>
      <xsl:otherwise>  if (!moves.length) return 0; // all is full: a draw&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="not($claims)">  if (!ahead) return <xsl:value-of select="$worth" />;&#10;</xsl:if>
    <xsl:choose>
      <xsl:when test="not($cuts)"><xsl:value-of select="concat('  return Math.max(...moves.map(move =&gt; ', $value, 'After(board, side, move, ahead)));&#10;}&#10;')" /></xsl:when>
      <xsl:otherwise>
        <xsl:if test="$claims">  const closing = moves.filter(move =&gt; closedBy(board, move).length); // first: often the best&#10;</xsl:if>
        <xsl:text>  for (const move of </xsl:text><xsl:choose><xsl:when test="$claims">new Set([...closing, ...moves])</xsl:when><xsl:otherwise>moves</xsl:otherwise></xsl:choose><xsl:text>) {
    atLeast = Math.max(atLeast, valueAfter(board, side, move, ahead, atLeast, atMost));
    if (atLeast &gt;= atMost) break;
  }
  return atLeast;
}
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('&#10;function ', $value, 'After(board, side, move, ahead', $between, ') {&#10;')" />
    <xsl:call-template name="next-board" />
    <xsl:if test="$ends != ''">  if (<xsl:value-of select="$ends" />) return won + ahead; // the sooner the better&#10;</xsl:if>
    <xsl:if test="$claims"><xsl:value-of select="concat('  if (closedBy(board, move).length) return ', $value, 'Of(next, side, ahead - 1', $between, '); // it goes again&#10;')" /></xsl:if>
    <xsl:value-of select="concat('  return -', $value, 'Of(next, otherSide(side), ahead - 1', $turned, ');&#10;}&#10;')" />
  </xsl:template>
  <xsl:template name="next-board"><xsl:text>  const </xsl:text><xsl:choose><xsl:when test="$moved">{ next } = move</xsl:when><xsl:otherwise>next = after(board, side, move)</xsl:otherwise></xsl:choose>;&#10;</xsl:template>

  <xsl:template name="playouts">
    <xsl:param name="worth" />
    <xsl:param name="ends" />
    <xsl:text>
const longestGame = 200; // moves by chance: then whoever is better off has it
const partWon = more =&gt; (Math.sign(more) + 1) / 2;

// What a side has won with a move, when both then go on by chance to the end; a draw is
// half.
function wonAfter(board, side, move) {
</xsl:text>
    <xsl:call-template name="next-board" />
    <xsl:if test="$ends != ''">  if (<xsl:value-of select="$ends" />) return won; // surely&#10;</xsl:if>
    <xsl:text>  return </xsl:text><xsl:if test="$claims">closedBy(board, move).length ? playedOut(next, side) : </xsl:if><xsl:text>1 - playedOut(next, otherSide(side));
}

// The same for whoever has the turn.
function playedOut(board, first) {
  let side = first;
  const ofFirst = part =&gt; side === first ? part : 1 - part;
  for (let i = 0; i &lt; longestGame; ++i) {
    const moves = movesOf(board, side);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$rules/flank"><xsl:text>    if (!moves.length) { // it passes, or nobody can go on
      if (!movesOf(board, otherSide(side)).length) return ofFirst(partWon(piecesOf(board, side)));
      side = otherSide(side);
      continue;
    }
</xsl:text></xsl:when>
      <xsl:when test="$claims">    if (!moves.length) return ofFirst(partWon(claimsOf(board, side)));&#10;</xsl:when>
      <xsl:when test="$moved">    if (!moves.length) return ofFirst(0); // it has lost&#10;</xsl:when>
      <xsl:otherwise>    if (!moves.length) return 0.5; // all is full&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>    const move = moves[Math.floor(between(0, moves.length))];
  </xsl:text><xsl:call-template name="next-board" />
    <xsl:if test="$ends != ''">    if (<xsl:value-of select="$ends" />) return ofFirst(1);&#10;</xsl:if>
    <xsl:text>    </xsl:text><xsl:if test="$claims">if (!closedBy(board, move).length) </xsl:if><xsl:text>side = otherSide(side);
    board = next;
  }
  return ofFirst(partWon(</xsl:text><xsl:value-of select="$worth" /><xsl:text>));
}
</xsl:text>
  </xsl:template>

  <!-- what the move is taken from -->
  <xsl:variable name="from"><xsl:choose><xsl:when test="$slips">from</xsl:when><xsl:otherwise>best</xsl:otherwise></xsl:choose></xsl:variable>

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
  return </xsl:text><xsl:choose>
      <xsl:when test="$moved"><xsl:value-of select="concat('board.reduce((sum, kind) =&gt; sum + (!kind ? 0 : ', substring('(kinds[kind].worth ?? 1) * ', 1, 99 * boolean($strategy/worth)), '(kinds[kind].side === side ? 1 : -1)), 0)')" /></xsl:when>
      <xsl:otherwise>board.reduce((sum, kind) =&gt; sum + (!kind ? 0 : kind === side ? 1 : -1), 0)</xsl:otherwise>
    </xsl:choose><xsl:text>;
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

  <!-- how near each is to a <connects> chain: with the other side answering every move -->
  <xsl:template match="strategy/chain | strategy/ways" mode="measure">
    <xsl:if test="not(preceding-sibling::chain or preceding-sibling::ways)">
      <xsl:text>
// How many moves a side still needs to reach each cell from an edge, if the other side
// always takes the best way on: so what counts is the second best of the cells beside it.
function movesFrom(edge, board, side) {
  const moves = cells.map(() =&gt; cells.length); // as good as never
  for (let nearer = true; nearer;) {
    nearer = false;
    for (const cell of cells) {
      if (board[cell] === otherSide(side)) continue;
      let [nearest, second] = [cells.length, cells.length];
      for (const next of neighbours[cell]) {
        if (moves[next] &lt; nearest) [nearest, second] = [moves[next], nearest];
        else if (moves[next] &lt; second) second = moves[next];
      }
      if (edge(cell)) nearest = second = 0;
      const now = board[cell] ? nearest : second + 1;
      if (now &gt;= moves[cell]) continue;
      moves[cell] = now;
      nearer = true;
    }
  }
  return moves;
}

// How many moves a side still needs to join its edges, and over how many cells it can.
function waysToJoin(board, side) {
  const [from, to] = goals[side].map(edge =&gt; movesFrom(edge, board, side));
  const moves = cells.filter(cell =&gt; !board[cell]).map(cell =&gt; from[cell] + to[cell]);
  const least = Math.min(...moves, 2 * cells.length); // or none is left
  return { least, ways: moves.filter(each =&gt; each === least).length };
}
</xsl:text>
    </xsl:if>
    <xsl:if test="self::chain"><xsl:text>
// How many moves fewer than the other a side needs.
function chainOf(board, side) {
  return waysToJoin(board, otherSide(side)).least - waysToJoin(board, side).least;
}
</xsl:text></xsl:if>
    <xsl:if test="self::ways"><xsl:text>
// How many more ways than the other it has.
function waysOf(board, side) {
  return waysToJoin(board, side).ways - waysToJoin(board, otherSide(side)).ways;
}
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template match="strategy/middle" mode="measure">
    <xsl:text>
// How much nearer the middle a side's pieces are than the other's, all together.
function nearMiddle(board, side) {
  return cells.reduce((sum, cell) =&gt; !board[cell] ? sum : sum + (board[cell] === side ? -1 : 1) * fromMiddle(cell), 0);
}
</xsl:text>
    <xsl:call-template name="from-middle" />
  </xsl:template>
  <xsl:template name="from-middle">
    <xsl:text>
// Steps from the middle of the board.
function fromMiddle(cell) {
  const across = cell % boardColumns - (boardColumns - 1) / 2;
  const down = Math.floor(cell / boardColumns) - (boardRows - 1) / 2;
  return Math.floor(</xsl:text><xsl:choose><xsl:when test="$hexes">(Math.abs(across) + Math.abs(down) + Math.abs(across + down)) / 2</xsl:when><xsl:otherwise>Math.abs(across) + Math.abs(down)</xsl:otherwise></xsl:choose><xsl:text>);
}
</xsl:text>
  </xsl:template>

  <xsl:template match="strategy/claims" mode="measure">
    <xsl:text>
// How many more a side has closed than the other.
function claimsOf(board, side) {
  return board.reduce((sum, kind) =&gt; sum + (kind === claimed[side]) - (kind === claimed[otherSide(side)]), 0);
}

// Whether what is beside a place has all its other places left still: a move there is as
// good as any other of that kind, so one of them is weighed for all.
function isQuiet(board, cell) {
  return neighbours[cell].every(box =&gt; board[box] !== </xsl:text><xsl:value-of select="concat($quote, $rules/close/@class, $quote)" /><xsl:text>
    || neighbours[box].every(each =&gt; isPlace(board[each])));
}
function unlike(board, moves) {
  const quiet = moves.find(move =&gt; isQuiet(board, move));
  return moves.filter(move =&gt; move === quiet || !isQuiet(board, move));
}
</xsl:text>
  </xsl:template>

  <!-- of a board whose pieces go somewhere: the cell of theirs that is furthest off -->
  <xsl:template match="strategy/toward | strategy/hindmost" mode="measure">
    <xsl:if test="not(preceding-sibling::toward or preceding-sibling::hindmost)">
      <xsl:if test="not(../middle)"><xsl:call-template name="from-middle" /></xsl:if>
      <xsl:text>
// The far end of where each side is going: the cell there that is furthest from the middle.
const farEnds = {
</xsl:text>
      <xsl:for-each select="$sides"><xsl:value-of select="concat('  ', ., ': farEnd(goals.', ., '),&#10;')" /></xsl:for-each>
      <xsl:text>};

function farEnd(goal) {
  return goal.reduce((far, cell) =&gt; fromMiddle(cell) &gt; fromMiddle(far) ? cell : far);
}

// How far each piece of a side is from there.
function stepsLeft(board, side) {
  const end = farEnds[side];
  return cells.filter(cell =&gt; sideOf(board, cell) === side).map(cell =&gt; {
    const across = end % boardColumns - cell % boardColumns;
    const down = Math.floor(end / boardColumns) - Math.floor(cell / boardColumns);
    return </xsl:text><xsl:choose><xsl:when test="$hexes">(Math.abs(across) + Math.abs(down) + Math.abs(across + down)) / 2</xsl:when><xsl:otherwise>Math.max(Math.abs(across), Math.abs(down))</xsl:otherwise></xsl:choose><xsl:text>;
  });
}
</xsl:text>
    </xsl:if>
    <xsl:if test="self::toward"><xsl:text>
// How many steps fewer than the other a side has left, all its pieces together.
function towardOf(board, side) {
  const all = side =&gt; stepsLeft(board, side).reduce((sum, steps) =&gt; sum + steps, 0);
  return all(otherSide(side)) - all(side);
}
</xsl:text></xsl:if>
    <xsl:if test="self::hindmost"><xsl:text>
// The same of the piece furthest behind alone.
function hindmostOf(board, side) {
  return Math.max(...stepsLeft(board, otherSide(side))) - Math.max(...stepsLeft(board, side));
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>

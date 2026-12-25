<?xml version="1.0" encoding="UTF-8"?>
<!-- boards.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A board: a <map> of cells whose pieces have <moves>. Its rules are functions of a
     plain list, what is in each cell, so that the game can ask them of the board as it
     is and the computer (thinking.xsl) of one it plays ahead on:

       boardNow()                  the class of the piece in each cell
       movesOf(board, side)        what a side can do
       after(board, side, move)    the board once it is done
       hasLine(board, side)        and what its <checks> ask

     A side is the class its player <owns>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="boards" select="$maps[*/moves]" />
  <xsl:variable name="board" select="$boards[1]" />
  <xsl:variable name="board-name"><xsl:apply-templates select="$board" mode="called" /></xsl:variable>
  <xsl:variable name="sided" select="$board/*[moves]" />
  <xsl:variable name="sides" select="$turn-takers/member/owns/@class" />
  <xsl:variable name="across-board" select="string-length($board/row[1])" />
  <xsl:variable name="down-board" select="count($board/row)" />

  <xsl:template match="map/group/moves | map/object/moves" mode="knows">
    <xsl:choose>
      <xsl:when test="$boards[2]">on a second map</xsl:when>
      <xsl:when test="count($sides) != 2 or $sided[not(@class = $sides)] or $sides[not(. = $sided/@class)]">of what is not one of two players'</xsl:when>
      <xsl:when test="contains(../@class, '-') or contains(../sprite/@name, '-') or not(../../row)">that a page cannot name</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member/owns[@class]" mode="knows" priority="2"><xsl:if test="not(@class = $sided/@class)">of what is not on a board</xsl:if></xsl:template>
  <xsl:template match="member/owns/@class" mode="knows" />

  <!-- <moves>: a piece that <fall />s lies on the floor or on another; one that
       <flank>s turns the other side's it shuts in, and must turn some. -->
  <xsl:variable name="rules" select="$sided[1]/moves" />
  <xsl:template match="moves/fall | moves/flank | flank/@class" mode="knows">
    <xsl:variable name="word" select="local-name(self::* | self::node()[not(self::*)]/..)" />
    <xsl:choose>
      <xsl:when test="$sided[count(moves) != 1 or count(moves/fall) != count($rules/fall) or count(moves/flank) != count($rules/flank)] or count($sided) != 2">of some pieces only</xsl:when>
      <xsl:when test="ancestor-or-self::flank[straight or not(@class = $sides[. != current()/ancestor::*[parent::map]/@class])]">that is not the other side's, or not every way</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- one goes <on> a place that waits for it, of two kinds maybe, a piece for each; and
       <close>s the boxes it walls in: they are its side's, and it goes again -->
  <xsl:variable name="claims" select="boolean($rules/close)" />
  <xsl:variable name="places" select="$sided[@class = $sides[1]]/moves/on/@class" />
  <xsl:template match="moves/on | moves/close | on/@class | close/@class | close/@object" mode="knows">
    <xsl:choose>
      <xsl:when test="$sided[count(moves) != 1 or count(moves/on) != 1 or count(moves/close) != 1 or moves/*[not(self::on or self::close)] or moves/close/@class != $rules/close/@class]">beside other moves, or of some pieces only</xsl:when>
      <xsl:when test="$sided[not(moves/on/@class = $places)] or count($sided) != 2 * count($places)">that both sides have not alike</xsl:when>
      <xsl:when test="$sided/moves/*/@class[not(. = $board/group/@class)] or $sided/moves/close/@object[not(. = $board/group/@name)]">that is not on the board</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- kind: 'x', of a piece; owns: 'x', of its player -->
  <xsl:template match="object | group" mode="board-fields">
    <xsl:param name="indent" />
    <xsl:choose>
      <xsl:when test="$moved and moves and count(ancestor::map | $board) = 1 and sprite[2]"><xsl:value-of select="concat($indent, 'get kind() { return `', @class, ' ${this.look}`; },&#10;')" /></xsl:when>
      <xsl:when test="($moved or $routed) and moves and count(ancestor::map | $board) = 1"><xsl:value-of select="concat($indent, 'kind: ', $quote)" /><xsl:apply-templates select="." mode="kind-of-piece" /><xsl:value-of select="concat($quote, ',&#10;')" /></xsl:when>
      <xsl:when test="$board and @class and ancestor::map and count(ancestor::map | $board | $onto-maps) = count($board | $onto-maps)"><xsl:value-of select="concat($indent, &quot;kind: '&quot;, @class, &quot;',&#10;&quot;)" /></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member" mode="board-fields">
    <xsl:param name="indent" />
    <xsl:if test="owns/@class"><xsl:value-of select="concat($indent, &quot;owns: '&quot;, owns/@class, &quot;',&#10;&quot;)" /></xsl:if>
  </xsl:template>

  <!-- <checks>, asked once a piece is on the board. -->
  <xsl:template match="map[*/moves]/checks" mode="knows" priority="2" />
  <xsl:template match="map[*/moves]/checks/line" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not(@class = $sides)">of no side</xsl:when>
      <xsl:when test="not(number(atleast) &gt; 1) or atleast != $board/checks/line[1]/atleast or boolean(straight) != boolean($board/checks/line[1]/straight)">of a number worked out, or not as another is</xsl:when>
      <xsl:when test="alike or clear or fall or take or moved">that asks more, or takes something away</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="board-checks" select="$board/checks[*[not(take)]]" />
  <xsl:variable name="board-lines" select="$board/checks/line[not(take)]" />
  <xsl:variable name="ask-board"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('check ', $board/@name)" /></xsl:call-template></xsl:variable>
  <xsl:template match="checks/line" mode="made">
    <xsl:value-of select="concat(&quot;hasLine(board, '&quot;, @class, &quot;')&quot;)" />
  </xsl:template>
  <!-- <connects>: a chain of its pieces from one edge to another -->
  <xsl:variable name="board-chains" select="$board/checks/connects" />
  <xsl:template match="map[*/moves]/checks/connects" mode="knows" priority="2"><xsl:if test="not(@class = $sides) or @class = preceding-sibling::connects/@class or not($board-chains/@class = $sides[1] and $board-chains/@class = $sides[2])">of no side, or not one a side</xsl:if></xsl:template>
  <xsl:template match="connects/@class | connects/@from | connects/@to" mode="knows" priority="2" />
  <xsl:template match="checks/connects" mode="made">
    <xsl:value-of select="concat(&quot;isJoined(board, '&quot;, @class, &quot;')&quot;)" />
  </xsl:template>
  <!-- the side that did this has won: hasLine(next, side) -->
  <xsl:template name="has-won">
    <xsl:param name="board" />
    <xsl:if test="$board-lines"><xsl:value-of select="concat('hasLine(', $board, ', side)')" /></xsl:if>
    <xsl:if test="$board-lines and $board-chains"> || </xsl:if>
    <xsl:if test="$board-chains"><xsl:value-of select="concat('isJoined(', $board, ', side)')" /></xsl:if>
    <xsl:if test="$towards"><xsl:value-of select="concat('hasArrived(', $board, ', side)')" /></xsl:if>
  </xsl:template>

  <!-- the letter of the rows a line that way is drawn with -->
  <xsl:template name="line-letters">
    <xsl:variable name="edges" select="$board/cells/edge" />
    <xsl:variable name="slants" select="$edges[falling or rising]" />
    <xsl:if test="not($edges[down])">!across ? undefined : </xsl:if>
    <xsl:value-of select="concat('!down ? ', $quote, $edges[across]/@char, $quote, ' : ')" />
    <xsl:if test="$edges[down]"><xsl:value-of select="concat('!across ? ', $quote, $edges[down]/@char, $quote, ' : ')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$slants">
        <xsl:text>across === down ? '</xsl:text><xsl:value-of select="concat(substring('\', 1, $edges[falling]/@char = '\'), $edges[falling]/@char)" /><xsl:text>' : '</xsl:text><xsl:value-of select="$edges[rising]/@char" /><xsl:text>'</xsl:text>
      </xsl:when>
      <xsl:otherwise>undefined</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="boards">
    <xsl:if test="$routed"><xsl:call-template name="routes" /></xsl:if>
    <xsl:if test="$board and not($routed)">
      <xsl:call-template name="gaps" />
      <xsl:text>
// The board as its rules see it: what is in each cell, row after row, the kind of
// a piece or nothing</xsl:text><xsl:if test="$supplies">; and how many each side has still to put</xsl:if><xsl:text>. The cells are counted from 0.
const boardColumns = </xsl:text><xsl:value-of select="$across-board" /><xsl:text>;
const boardRows = </xsl:text><xsl:value-of select="$down-board" /><xsl:text>;
const cells = [...Array(boardColumns * boardRows).keys()]</xsl:text><xsl:if test="$gapped"><xsl:value-of select="concat('&#10;  .filter(cell =&gt; isCell(', $board-name, ', cell % boardColumns + 1, Math.floor(cell / boardColumns) + 1))')" /></xsl:if><xsl:text>;

function boardNow() {
  const board = [];
  for (const piece of </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things.flat()) board[cellOf(piece)] = piece.kind;
</xsl:text>
      <xsl:if test="$supplies"><xsl:text>  board.supply = { </xsl:text><xsl:for-each select="$turn-takers/member"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(owns/@class, ': ')" /><xsl:apply-templates select="." mode="called" />.supply</xsl:for-each><xsl:text> };&#10;</xsl:text></xsl:if>
      <xsl:text>  return board;
}

function cellOf({ column, row }) {
  return (row - 1) * boardColumns + column - 1;
}

</xsl:text>
      <xsl:choose>
        <xsl:when test="$board/cells/edge"><xsl:text>// The cell at the far end of the line drawn from another that way, where there is one.
function cellFrom(cell, across, down) {
  const line = </xsl:text><xsl:call-template name="line-letters" /><xsl:text>;
  let column = cell % boardColumns + across;
  let row = Math.floor(cell / boardColumns) + down;
  const letter = () =&gt; </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.rows[row]?.[column];
  if (letter() !== line) return undefined;
  while (letter() === line) {
    column += across;
    row += down;
  }
  return isCell(</xsl:text><xsl:value-of select="$board-name" /><xsl:text>, column + 1, row + 1) ? row * boardColumns + column : undefined;
}
</xsl:text></xsl:when>
        <xsl:when test="$gapped"><xsl:text>// The cell so far across and down from another, where there is one.
function cellFrom(cell, across, down) {
  const column = cell % boardColumns + across;
  const row = Math.floor(cell / boardColumns) + down;
  return isCell(</xsl:text><xsl:value-of select="$board-name" /><xsl:text>, column + 1, row + 1) ? row * boardColumns + column : undefined;
}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>// The cell so far across and down from another, where the board goes on that far.
function cellFrom(cell, across, down) {
  const column = cell % boardColumns + across;
  const row = Math.floor(cell / boardColumns) + down;
  return column &gt;= 0 &amp;&amp; column &lt; boardColumns &amp;&amp; row &gt;= 0 &amp;&amp; row &lt; boardRows ? row * boardColumns + column : undefined;
}
</xsl:text></xsl:otherwise></xsl:choose><xsl:text>
function otherSide(side) {
  return side === </xsl:text><xsl:value-of select="$quote" /><xsl:value-of select="$sides[1]" /><xsl:value-of select="$quote" /><xsl:text> ? </xsl:text><xsl:value-of select="$quote" /><xsl:value-of select="$sides[2]" /><xsl:value-of select="$quote" /><xsl:text> : </xsl:text><xsl:value-of select="$quote" /><xsl:value-of select="$sides[1]" /><xsl:value-of select="$quote" /><xsl:text>;
}
</xsl:text>
      <xsl:if test="$moved"><xsl:call-template name="pieces" /></xsl:if>
      <xsl:if test="not($moved)"><xsl:text>
// The cells a side can put a piece in</xsl:text><xsl:if test="$rules/fall">: the lowest that is free, of each column</xsl:if><xsl:if test="$rules/flank">: where it turns some</xsl:if><xsl:if test="$claims">: the places left, the same for both</xsl:if><xsl:text>.
function movesOf(board, side) {
  return cells.filter(cell =&gt; </xsl:text>
      <xsl:choose>
        <xsl:when test="$rules/fall">!board[cell] &amp;&amp; (!cellFrom(cell, 0, 1) || board[cellFrom(cell, 0, 1)])</xsl:when>
        <xsl:when test="$rules/flank">turnedBy(board, side, cell).length</xsl:when>
        <xsl:when test="$claims">isPlace(board[cell])</xsl:when>
        <xsl:otherwise>!board[cell]</xsl:otherwise>
      </xsl:choose>
      <xsl:text>);
}

// The board once a side has put a piece there.
function after(board, side, cell) {
  const next = [...board];
  </xsl:text><xsl:choose><xsl:when test="$rules/flank">for (const each of [cell, ...turnedBy(board, side, cell)]) next[each] = side;</xsl:when><xsl:when test="$claims">for (const box of closedBy(board, cell)) next[box] = claimed[side];
  next[cell] = side;</xsl:when><xsl:otherwise>next[cell] = side;</xsl:otherwise></xsl:choose><xsl:text>
  return next;
}
</xsl:text></xsl:if>
      <xsl:if test="$rules/flank">
        <xsl:text>
// The pieces a new one there would turn: those of the other side in a row from it, on any
// way, with one of its own behind them.
function turnedBy(board, side, cell) {
  const turned = [];
  if (board[cell]) return turned;
  for (const [across, down] of everyWay) {
    let last = cellFrom(cell, across, down);
    if (board[last] !== otherSide(side)) continue;
    while (board[last] === otherSide(side)) last = cellFrom(last, across, down);
    if (board[last] !== side) continue;
    for (let each = cellFrom(cell, across, down); each !== last; each = cellFrom(each, across, down)) turned.push(each);
  }
  return turned;
}

const everyWay = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]];
</xsl:text>
      </xsl:if>
      <xsl:if test="$board-chains or $claims">
        <xsl:text>
// The cells beside each cell</xsl:text><xsl:if test="$hexes">, a hexagon</xsl:if><xsl:text>.
const beside = [</xsl:text><xsl:choose><xsl:when test="$hexes">[0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1]</xsl:when><xsl:otherwise>[0, -1], [-1, 0], [1, 0], [0, 1]</xsl:otherwise></xsl:choose><xsl:text>];
const neighbours = cells.map(cell => beside
  .map(([across, down]) => cellFrom(cell, across, down))
  .filter(next => next !== undefined));
</xsl:text>
      </xsl:if>
      <xsl:if test="$claims">
        <xsl:text>
const isPlace = kind =&gt; </xsl:text><xsl:for-each select="$places"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat('kind === ', $quote, ., $quote)" /></xsl:for-each><xsl:text>;

// The </xsl:text><xsl:value-of select="$rules/close/@class" /><xsl:text> pieces that a new one in a cell would close: this was the last place around them.
function closedBy(board, cell) {
  return neighbours[cell].filter(box =&gt; board[box] === </xsl:text><xsl:value-of select="concat($quote, $rules/close/@class, $quote)" /><xsl:text> &amp;&amp; neighbours[box].length === 4
    &amp;&amp; neighbours[box].every(each =&gt; each === cell || board[each] &amp;&amp; !isPlace(board[each])));
}

// What a closed one becomes, whoever closed it.
const claimed = { </xsl:text><xsl:for-each select="$sides"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat(., ': ', $quote, $board/group[@name = $sided[@class = current()][1]/moves/close/@object]/@class, $quote)" /></xsl:for-each><xsl:text> };
</xsl:text>
      </xsl:if>
      <xsl:if test="$marks or $moved or $rules/flank or $claims">
        <xsl:text>
// A thing into a cell of the board, or of a map that lies as it does.
function putOnBoard(thing, map, cell) {
  putInCell(thing, map, cell % boardColumns + 1, Math.floor(cell / boardColumns) + 1);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$goings/@class or $takings or $rules/flank or $claims">
        <xsl:text>
// What is in a cell of the board is there no more.
function takeOff(cell) {
  for (const pieces of </xsl:text><xsl:value-of select="$board-name" /><xsl:text>.things</xsl:text><xsl:if test="$board/object">.filter(Array.isArray)</xsl:if><xsl:text>) {
    const at = pieces.findIndex(piece =&gt; cellOf(piece) === cell);
    if (at &gt;= 0) pieces.splice(at, 1);
  }
}
</xsl:text>
      </xsl:if>
      
      <xsl:if test="$board-lines">
        <xsl:text>
// Every stretch of </xsl:text><xsl:value-of select="number($board-lines/atleast)" /><xsl:text> cells that can be a line: across, down</xsl:text><xsl:value-of select="substring(' or on a slant', 1, 14 * not($board-lines/straight))" /><xsl:text>.
const stretches = cells.flatMap(cell =&gt; [[1, 0], [0, 1]</xsl:text><xsl:value-of select="substring(', [1, 1], [1, -1]', 1, 17 * not($board-lines/straight))" /><xsl:text>]
  .map(([across, down]) =&gt; [</xsl:text>
        <xsl:call-template name="numbers-to"><xsl:with-param name="last" select="$board-lines/atleast - 1" /></xsl:call-template>
        <xsl:text>].map(step => cellFrom(cell, across * step, down * step)))
  .filter(stretch => !stretch.includes(undefined)));

function hasLine(board, side) {
  return stretches.some(stretch => stretch.every(cell => board[cell] === side));
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$board-chains">
        <xsl:text>
// Whether a cell is at an edge, and the two edges each side is to join.
const edges = {
  top: cell => cell &lt; boardColumns,
  bottom: cell => cell >= boardColumns * (boardRows - 1),
  left: cell => cell % boardColumns === 0,
  right: cell => cell % boardColumns === boardColumns - 1,
};
const goals = {
</xsl:text>
        <xsl:for-each select="$board-chains"><xsl:value-of select="concat('  ', @class, ': [edges.', @from, ', edges.', @to, '],&#10;')" /></xsl:for-each>
        <xsl:text>};

// Whether a chain of a side's pieces, each beside the next, joins its two edges.
function isJoined(board, side) {
  const [from, to] = goals[side];
  const chain = new Set(cells.filter(cell => from(cell) &amp;&amp; board[cell] === side));
  for (const cell of chain) { // it grows meanwhile
    if (to(cell)) return true;
    for (const next of neighbours[cell]) if (board[next] === side) chain.add(next);
  }
  return false;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$board-checks">
        <xsl:value-of select="concat('&#10;// What comes of the ', $board-name, ' as it is now.&#10;function ', $ask-board, '() {&#10;  const board = boardNow();&#10;')" />
        <xsl:for-each select="$board-checks/*">
          <xsl:text>  if (</xsl:text><xsl:apply-templates select="." mode="made" /><xsl:text>) {&#10;</xsl:text>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::atleast or self::straight)]" /><xsl:with-param name="indent" select="'    '" /></xsl:call-template>
          <xsl:text>  }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>}&#10;</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:variable name="quote">'</xsl:variable>
  <!-- 0, 1, 2 -->
  <xsl:template name="numbers-to">
    <xsl:param name="last" />
    <xsl:param name="from" select="0" />
    <xsl:value-of select="$from" />
    <xsl:if test="$from &lt; $last"><xsl:text>, </xsl:text><xsl:call-template name="numbers-to"><xsl:with-param name="last" select="$last" /><xsl:with-param name="from" select="$from + 1" /></xsl:call-template></xsl:if>
  </xsl:template>
</xsl:stylesheet>

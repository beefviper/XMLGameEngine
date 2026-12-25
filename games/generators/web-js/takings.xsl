<?xml version="1.0" encoding="UTF-8"?>
<!-- takings.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Boards (pieces.xsl) whose pieces are put first, as many as each side's <supply>, then
     moved, and where a <line> made with a <take /> lets its side take a piece of the
     other: the picker is taking until it does. A side with few left may <fly>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="supplies" select="$sided/moves/supply" />
  <xsl:variable name="flies" select="$sided/moves/fly" />
  <xsl:variable name="takings" select="$board/checks/line[take]" />

  <xsl:template match="moves/supply | moves/fly" mode="knows">
    <xsl:choose>
      <xsl:when test="not($moved) or $sided[2]/following-sibling::*[moves] or $looked">beside pieces of many kinds</xsl:when>
      <xsl:when test="$sided[count(moves/supply) != count($rules/supply)]">of some pieces only</xsl:when>
      <xsl:when test="self::supply and $run">beside runs of jumps</xsl:when>
      <xsl:when test="string(number(self::supply | atmost)) = 'NaN'">worked out</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="moves/fly/atmost" mode="knows" />

  <xsl:template match="map[*/moves]/checks/line[take]" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="not($moved) or $run or $picker[not(actions//take)]">of pieces that nothing takes</xsl:when>
      <xsl:when test="$takings[2] or $board/checks/*[2]">beside another</xsl:when>
      <xsl:when test="@* or alike or clear or fall or not(moved and straight and take/spare) or not(number(atleast) &gt; 1)">that asks less, or more</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map[*/moves]/checks/line/take | map[*/moves]/checks/line/take/spare | map[*/moves]/checks/line/moved" mode="knows" priority="4" />

  <!-- a player's own number, of the pieces it has still to put -->
  <xsl:template match="member" mode="supply-field">
    <xsl:param name="indent" />
    <xsl:for-each select="$sided[@class = current()/owns/@class]/moves/supply"><xsl:value-of select="concat($indent, 'supply: ', number(.), ',&#10;')" /></xsl:for-each>
  </xsl:template>
  <xsl:template name="supplies-again">
    <xsl:for-each select="$supplies"><xsl:text>  </xsl:text><xsl:apply-templates select="$turn-takers/member[owns/@class = current()/../../@class]" mode="called" /><xsl:value-of select="concat('.supply = ', number(.), ';&#10;')" /></xsl:for-each>
  </xsl:template>

  <xsl:template name="takings">
    <xsl:if test="$takings">
      <xsl:text>
// Whether the piece in a cell is one of </xsl:text><xsl:value-of select="number($takings/atleast)" /><xsl:text> of its side in a row, across or down.
function inLine(board, cell) {
  const along = (across, down) =&gt; {
    let length = 0;
    for (let on = cellFrom(cell, across, down); on !== undefined &amp;&amp; board[on] === board[cell]; on = cellFrom(on, across, down)) ++length;
    return length;
  };
  return 1 + along(1, 0) + along(-1, 0) &gt;= </xsl:text><xsl:value-of select="number($takings/atleast)" /><xsl:text> || 1 + along(0, 1) + along(0, -1) &gt;= </xsl:text><xsl:value-of select="number($takings/atleast)" /><xsl:text>;
}

// The pieces of a side that can be taken: those in no line, or when all are in one, any.
function takeable(board, side) {
  const all = cells.filter(cell =&gt; sideOf(board, cell) === side);
  const loose = all.filter(cell =&gt; !inLine(board, cell));
  return loose.length ? loose : all;
}

// Those of a side's moves that make a line, one for each piece that can be taken then.
function withTakes(board, side, moves) {
  const others = takeable(board, otherSide(side));
  return moves.flatMap(move =&gt; {
    const { way, next } = move;
    if (!others.length || !inLine(next, way[way.length - 1])) return [move];
    return others.map(cell =&gt; ({ way: [...way, cell], next: </xsl:text><xsl:choose><xsl:when test="$supplies">withPiece(next, cell, undefined)</xsl:when><xsl:otherwise>next.map((kind, at) =&gt; at === cell ? undefined : kind)</xsl:otherwise></xsl:choose><xsl:text> }));
  });
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the picker's -->
  <xsl:template match="map/object/actions/action/take[not(@* or node())]" mode="knows"><xsl:if test="not($takings) or count(ancestor::object | $picker) != 1">of what no line lets take</xsl:if></xsl:template>
  <xsl:template match="map/object/actions/action/take" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('take(', $it, ')')" /></xsl:template>
  <xsl:template name="taking">
    <xsl:if test="$takings">
      <xsl:text>
// Takes the piece of the other side in the cell it is at, when a line lets it. Whether
// that could be.
function take(picker) {
  const cell = cellOf(picker);
  if (!picker.taking || !takeable(boardNow(), otherSide(onTurn().owns)).includes(cell)) return false;
  takeOff(cell);
  picker.taking = false;
  return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="condition[@object][@variable = 'taking'][equal = 1]" mode="test" priority="3"><xsl:apply-templates select="$picker" mode="called" />.taking</xsl:template>
</xsl:stylesheet>

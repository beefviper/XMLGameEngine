<?xml version="1.0" encoding="UTF-8"?>
<!-- put.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <put />: a new piece of the player whose turn it is, on the board (boards.xsl) in
     the cell the thing that puts it is at, where the rules let one be. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/object/actions/action/put[not(@* or node())]" mode="knows"><xsl:if test="not($board)">on no board</xsl:if></xsl:template>
  <xsl:template match="put" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('put(', $it, ')')" /></xsl:template>

  <xsl:template match="put" mode="function-of">
    <xsl:text>
// A new piece of the one whose turn it is, </xsl:text><xsl:choose><xsl:when test="$rules/fall">in the column another thing is in: it falls as far
// as it can</xsl:when><xsl:otherwise>in the cell another thing is at</xsl:otherwise></xsl:choose><xsl:text>. Whether
// it may be there.
function put(at) {
  const side = onTurn().owns;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$rules/fall">
        <xsl:text>  const cell = movesOf(boardNow(), side).find(cell =&gt; cell % boardColumns === at.column - 1);
  if (cell === undefined) return false;
</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>  const cell = cellOf(at);
  if (!movesOf(boardNow(), side).includes(cell)) return false;
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="another"><xsl:value-of select="concat('side === ', $quote, $sides[1], $quote, ' ? ')" /><xsl:apply-templates select="$sided[@class = $sides[1]][1]" mode="maker-name" /><xsl:text> : </xsl:text><xsl:apply-templates select="$sided[@class = $sides[2]][1]" mode="maker-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$rules/flank">
        <xsl:value-of select="concat('  const another = ', $another, ';&#10;')" />
        <xsl:text>  for (const each of [cell, ...turnedBy(boardNow(), side, cell)]) {
    takeOff(each);
    putOnBoard(another(), </xsl:text><xsl:value-of select="$board-name" /><xsl:text>, each);
  }
</xsl:text>
      </xsl:when>
      <xsl:when test="$marks">
        <xsl:value-of select="concat('  const another = ', $another, ';&#10;  putOnBoard(another(), ', $board-name, ', cell);&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('  const another = ', $another, ';&#10;  putInCell(another(), ', $board-name, ', at.column, at.row);&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$marks/self::last"><xsl:text>  lastMove = [cell];&#10;</xsl:text></xsl:if>
    <xsl:if test="$board-checks"><xsl:value-of select="concat('  ', $ask-board, '();&#10;')" /></xsl:if>
    <xsl:text>  return true;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>

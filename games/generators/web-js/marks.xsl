<?xml version="1.0" encoding="UTF-8"?>
<!-- marks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- The <marks> of what puts or moves pieces on a board (boards.xsl): where the <last>
     move was, where a piece may be <put>. Each is a list of its own, on a map that lies
     as the board does, laid anew each frame. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="marks" select="$board/../map/object/marks[not(landing)]/*" />
  <xsl:template match="object/marks[last or put]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not($board)">of no board</xsl:when>
      <xsl:when test="*/@object != *[1]/@object and $maps[*/@name = current()/*/@object][2]">on maps apart</xsl:when>
      <xsl:when test="$maps[*/@name = current()/*/@object][normalize-space(tile) != normalize-space($board/tile) or normalize-space(position) != normalize-space($board/position)]">on a map laid in another place</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="marks/last | marks/put | marks/last/@object | marks/put/@object" mode="knows" />
  <xsl:template match="marks/*/@variable" mode="knows"><xsl:if test="not($objects[@name = substring-before(current(), '.')]/variables/variable/@name = substring-after(., '.'))">of no thing's number</xsl:if></xsl:template>

  <xsl:template match="marks/last" mode="cells">lastMove</xsl:template>
  <xsl:template match="marks/put" mode="cells">movesOf(boardNow(), onTurn().owns)</xsl:template>

  <xsl:template name="marks">
    <xsl:if test="$marks">
      <xsl:if test="$marks/self::last"><xsl:text>
// The cells of the last move.
let lastMove = [];
</xsl:text></xsl:if>
      <xsl:text>
// The marks, laid where they belong now.
function showMarks() {
</xsl:text>
      <xsl:for-each select="$marks">
        <xsl:variable name="mark" select="$maps/group[@name = current()/@object]" />
        <xsl:text>  layMarks(</xsl:text><xsl:apply-templates select="$mark" mode="called" /><xsl:text>, </xsl:text><xsl:apply-templates select="$mark" mode="maker-name" /><xsl:text>, </xsl:text>
        <xsl:if test="@variable"><xsl:apply-templates select="@variable" mode="value" /><xsl:text> ? </xsl:text></xsl:if>
        <xsl:apply-templates select="." mode="cells" />
        <xsl:if test="@variable"> : []</xsl:if>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}

function layMarks(laid, another, cells) {
  laid.length = 0;
  for (const cell of cells) putOnBoard(another(), </xsl:text><xsl:apply-templates select="$maps[group/@name = $marks[1]/@object]" mode="called" /><xsl:text>, cell);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>

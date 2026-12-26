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

  <xsl:variable name="marks" select="$board/../map/object/marks[not(landing)]/*[@object = $maps/*/@name]" />
  <xsl:template match="object/marks[last or put or held or moves or movable]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="not($board)">of no board</xsl:when>
      <xsl:when test="*/@object != *[1]/@object and $maps[*/@name = current()/*/@object][2]">on maps apart</xsl:when>
      <xsl:when test="$maps[*/@name = current()/*/@object][normalize-space(tile) != normalize-space($board/tile) or normalize-space(position) != normalize-space($board/position)]">on a map laid in another place</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="marks/last | marks/put | marks/last/@object | marks/put/@object" mode="knows" />
  <xsl:template match="marks/*/@variable" mode="knows"><xsl:if test="not($objects[@name = substring-before(current(), '.')]/variables/variable/@name = substring-after(., '.'))">of no thing's number</xsl:if></xsl:template>

  <!-- what is held, where that can go, and what can go anywhere; some while the picker
       has one look only -->
  <xsl:template match="object/marks/@sprite[. = ../../sprite/@name]" mode="knows" />
  <xsl:template match="marks/held | marks/moves | marks/movable | marks/held/@object | marks/moves/@object | marks/movable/@object" mode="knows" priority="2"><xsl:if test="not($moved or $routed and not(self::movable))">of what has no moves</xsl:if></xsl:template>
  <xsl:template match="marks/held" mode="cells">[cellOf(<xsl:apply-templates select="$picker" mode="called" />.holds)]</xsl:template>
  <xsl:template match="marks/moves[//moves/route]" mode="cells" priority="2">
    <xsl:variable name="it"><xsl:apply-templates select="$picker" mode="called" /></xsl:variable>
    <xsl:value-of select="concat('movesFrom(', $it, '.holds).map(({ to }) =&gt; routes[', $it, '.holds.kind][to])')" />
  </xsl:template>
  <xsl:template match="marks/moves" mode="cells">
    <xsl:variable name="it"><xsl:apply-templates select="$picker" mode="called" /></xsl:variable>
    <xsl:value-of select="concat($can-go, '(boardNow(), cellOf(', $it, '.holds)', substring(concat(', ', $it, '.onRun'), 1, 99 * $run), ').map(({ to }) =&gt; to)')" />
    <xsl:if test="$run and $leaps"><xsl:value-of select="concat('.filter(to =&gt; !', $it, '.onRun || to !== ', $it, '.from)')" /></xsl:if>
  </xsl:template>
  <xsl:template match="marks/movable" mode="cells"><xsl:value-of select="$board-name" />.things.flat().filter(canMove).map(cellOf)</xsl:template>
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
        <xsl:if test="self::held or self::moves"><xsl:apply-templates select="$picker" mode="called" /><xsl:text>.holds</xsl:text></xsl:if>
        <xsl:if test="../@sprite and not((self::held or self::moves))"><xsl:apply-templates select="$picker" mode="called" /><xsl:value-of select="concat('.look === ', $quote, ../@sprite, $quote)" /></xsl:if>
        <xsl:if test="@variable"><xsl:if test="../@sprite or self::held or self::moves"> &amp;&amp; </xsl:if><xsl:apply-templates select="@variable" mode="value" /></xsl:if>
        <xsl:if test="@variable or ../@sprite or self::held or self::moves"> ? </xsl:if>
        <xsl:apply-templates select="." mode="cells" />
        <xsl:if test="@variable or ../@sprite or self::held or self::moves"> : []</xsl:if>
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

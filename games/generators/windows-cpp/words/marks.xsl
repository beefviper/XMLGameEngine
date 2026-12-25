<?xml version="1.0" encoding="UTF-8"?>
<!-- marks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <marks> of what picks on a board: a thing of a map of their own in each cell they
     are about, put there again when something on the board changed. Each word says
     which cells, in mode `marked-cells`. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="board-marks" select="$maps/object/marks/*[not(self::landing)]" />
  <xsl:variable name="last-marked" select="$board-marks[self::last]" />

  <xsl:template match="map/object/marks[not(landing)]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="not($pieces)">over no board</xsl:when>
      <xsl:when test="$board-marks/ancestor::object[count(. | current()/..) != 1]">of more than one that picks</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="map/object/marks[not(landing)]/@sprite | marks/*[not(self::landing)]/@object | marks/*[not(self::landing)]/@variable" mode="knows" />
  <xsl:template match="map/object/marks/*[self::last or self::put][not(* or @class)]" mode="knows" priority="2" />

  <xsl:template match="marks/last" mode="marked-cells">lastMove</xsl:template>
  <xsl:template match="marks/put" mode="marked-cells">now.puts(seat())</xsl:template>

  <xsl:template name="mark-names"><xsl:if test="$board-marks">&#9;&#9;void showMarks();&#10;</xsl:if></xsl:template>
  <xsl:template name="mark-fields">
    <xsl:if test="$last-marked">&#10;&#9;&#9;std::vector&lt;Cell&gt; lastMove; // where it began and where it ended&#10;</xsl:if>
  </xsl:template>
  <!-- in newGame() -->
  <xsl:template name="marks-again"><xsl:if test="$last-marked">&#9;&#9;lastMove.clear();&#10;</xsl:if></xsl:template>

  <xsl:template name="mark-functions">
    <xsl:if test="$board-marks">
      <xsl:text>
	// A mark in each cell there is something to show about.
	void Game::showMarks()
	{
</xsl:text>
      <xsl:if test="$board-marks[not(self::last or self::held or $racing)]">&#9;&#9;const Board now = boardNow();&#10;</xsl:if>
      <xsl:for-each select="$board-marks">
        <xsl:variable name="mark" select="$map-groups[@name = current()/@object]" />
        <xsl:variable name="on">
          <xsl:if test="../@sprite">
            <xsl:apply-templates select="../.." mode="field" /><xsl:text>.look == </xsl:text>
            <xsl:variable name="sprite" select="../@sprite" /><xsl:for-each select="../.."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
          </xsl:if>
          <xsl:if test="../@sprite and @variable"> &amp;&amp; </xsl:if>
          <xsl:if test="@variable"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@variable" /></xsl:call-template> != 0</xsl:if>
        </xsl:variable>
        <xsl:text>&#9;&#9;markCells(</xsl:text><xsl:apply-templates select="$mark" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$mark/.." mode="field" /><xsl:text>, </xsl:text>
        <xsl:if test="$on != ''"><xsl:value-of select="concat($on, ' ? ', substring('(', 1, number(self::held or self::moves)))" /></xsl:if>
        <xsl:apply-templates select="." mode="marked-cells" />
        <xsl:if test="$on != '' and (self::held or self::moves)">)</xsl:if>
        <xsl:if test="$on != ''"> : std::vector&lt;Cell&gt;{}</xsl:if>
        <xsl:text>, [this] { make</xsl:text><xsl:apply-templates select="$mark" mode="title" /><xsl:text>(); });&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="mark-verbs">
    <xsl:if test="$board-marks">
      <xsl:text>
// One mark in each of the cells, more of them made where there are too few.
template &lt;typename Make&gt;
void markCells(std::list&lt;Thing&gt;&amp; marks, const Map&amp; map, const std::vector&lt;Cell&gt;&amp; cells, const Make&amp; make)
{
	while (marks.size() &lt; cells.size()) { make(); }
	marks.resize(cells.size());
	auto mark = marks.begin();
	for (const Cell cell : cells) { putInCell(*mark++, map, cell); }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>

<?xml version="1.0" encoding="UTF-8"?>
<!-- checks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- The <checks> of a map, asked when something settles in it: checkBoard(). <full>
     finds each row with something of a class in every cell, from the bottom up;
     what it says to do then is done once for each. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="checked" select="$maps[checks]" />

  <xsl:template match="map[group/shape]/checks | checks/full | checks/full/@class | full/clear[not(* or @*)] | full/collapse[not(* or @*)]" mode="knows" />
  <xsl:template match="checks/full" mode="knows" priority="2"><xsl:if test="count(ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]) != 1">of several kinds of things</xsl:if></xsl:template>
  <xsl:template match="full/collapse" mode="knows" priority="2"><xsl:if test="not(../clear)">of a row that is not cleared</xsl:if></xsl:template>

  <xsl:template match="map" mode="check-name"><xsl:text>check</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template name="check-names"><xsl:for-each select="$checked"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="check-name" /><xsl:text>();&#10;</xsl:text></xsl:for-each></xsl:template>
  <xsl:template name="check-functions">
    <xsl:for-each select="$checked">
      <xsl:text>&#10;&#9;void Game::</xsl:text><xsl:apply-templates select="." mode="check-name" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="checks/*" mode="check" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="full" mode="check">
    <xsl:variable name="group" select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" />
    <xsl:variable name="type"><xsl:apply-templates select="$group" mode="type" /></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="$group" mode="one" /></xsl:variable>
    <xsl:variable name="all"><xsl:apply-templates select="$group" mode="field" /></xsl:variable>
    <xsl:variable name="map"><xsl:apply-templates select="ancestor::map" mode="field" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;// each full row, from the bottom up', substring('; the one that comes down in its place is looked at too', 1, 99 * boolean(collapse)), '&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (int row = static_cast&lt;int&gt;(', $map, '.rows.size()); row &gt;= 1;)')" />
    <xsl:text>
		{
			const auto inRow = [row](const Thing&amp; each) { return each.cell.row == row &amp;&amp; !each.gone; };
			if (std::count_if(</xsl:text><xsl:value-of select="concat($all, '.begin(), ', $all, '.end(), inRow) &lt; ', ancestor::map/columns)" /><xsl:text>)
			{
				--row;
				continue;
			}
</xsl:text>
    <xsl:for-each select="*">
      <xsl:choose>
        <xsl:when test="self::clear"><xsl:value-of select="concat('&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ') { if (inRow(', $one, ')) { despawn(', $one, '); } }&#10;')" /></xsl:when>
        <xsl:when test="self::collapse"><xsl:value-of select="concat('&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ') { if (', $one, '.cell.row &lt; row) { putInCell(', $one, ', ', $map, ', beside(', $one, '.cell, Side::Bottom)); } }&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="not(clear)">&#9;&#9;&#9;--row;&#10;</xsl:if>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

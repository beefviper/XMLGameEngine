<?xml version="1.0" encoding="UTF-8"?>
<!-- rows.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <columns> and <rows>: a block of things all alike, an array of them. The verb
     arrange() puts each in its place. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="grids" select="$kinds[columns | rows]" />

  <xsl:template match="group/columns | group/rows | group/padding | padding/x | padding/y" mode="knows" />
  <xsl:template match="group[columns | rows]" mode="knows">
    <xsl:choose>
      <xsl:when test="velocity | actions | variables | collisions/collision/reset | collisions/collision[@variable]">rows of things that do more than stand there</xsl:when>
      <xsl:when test="string(number((columns | rows)[1])) = 'NaN' or string(number((columns | rows)[last()])) = 'NaN'">as many as a name says</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="group" mode="how-many">
    <xsl:variable name="across"><xsl:choose><xsl:when test="columns"><xsl:value-of select="number(columns)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="down"><xsl:choose><xsl:when test="rows"><xsl:value-of select="number(rows)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="$across * $down" />
  </xsl:template>

  <xsl:template match="group[columns | rows]" mode="create">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;for (Thing&amp; thing : ', $field, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="'thing'" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
    <xsl:if test="hidden">&#9;&#9;&#9;thing.visible = false;&#10;</xsl:if>
    <xsl:value-of select="concat('&#9;&#9;}&#10;&#9;&#9;arrange(', $field, ', ')" />
    <xsl:choose><xsl:when test="columns"><xsl:value-of select="number(columns)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'padding'" /></xsl:call-template>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="group[columns | rows]" mode="loop">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'for (Thing&amp; ')" /><xsl:apply-templates select="." mode="one" />
    <xsl:text> : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>)&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group[columns | rows]" mode="it"><xsl:apply-templates select="." mode="one" /></xsl:template>

  <!-- how wide or high the whole block is, for <centered /> -->
  <xsl:template match="group[columns | rows]" mode="extent">
    <xsl:param name="axis" />
    <xsl:variable name="count"><xsl:choose>
      <xsl:when test="$axis = 'x' and columns"><xsl:value-of select="number(columns)" /></xsl:when>
      <xsl:when test="$axis = 'y' and rows"><xsl:value-of select="number(rows)" /></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:variable name="one" select="(sprite/rectangle/width[$axis = 'x'] | sprite/rectangle/height[$axis = 'y'])" />
    <xsl:variable name="gap" select="padding/*[name() = $axis]" />
    <xsl:choose>
      <xsl:when test="$count = 1"><xsl:apply-templates select="$one" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$count" /><xsl:text> * </xsl:text><xsl:apply-templates select="$one" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
        <xsl:if test="$gap"><xsl:value-of select="concat(' - ', $count - 1, ' * ')" /><xsl:apply-templates select="$gap" mode="value"><xsl:with-param name="wrap" select="3" /></xsl:apply-templates></xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="arrange">
// In rows of that many across, the first of them at `corner` and `gap` between.
inline void arrange(std::span&lt;Thing&gt; things, std::size_t across, sf::Vector2f corner, sf::Vector2f gap)
{
	for (std::size_t i = 0; i &lt; things.size(); ++i)
	{
		const sf::Vector2f pitch = things[i].size + gap;
		const auto column = static_cast&lt;float&gt;(i % across);
		const auto row = static_cast&lt;float&gt;(i / across);
		things[i].position = corner + sf::Vector2f{ column * pitch.x, row * pitch.y };
	}
}
</xsl:template>
</xsl:stylesheet>

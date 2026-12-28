<?xml version="1.0" encoding="UTF-8"?>
<!-- despawn.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <despawn />: one of a map's group, or a copy of a piece, is out of the game at
     once, and off its list when the frame is over. <despawn object="...">: all of
     them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group/collisions//collision/despawn[not(@*)]" mode="knows">
    <xsl:if test="ancestor::map/object/chain/@object = ancestor::group/@name">of what follows something</xsl:if>
  </xsl:template>

  <xsl:template match="map/group/actions//despawn[not(@* or node())]" mode="knows" />
  <xsl:template match="group[@copies]//despawn[not(@* or node())] | group[group/@copies]//despawn[not(@* or node())]" mode="knows" />
  <xsl:template match="despawn[@object] | despawn/@object" mode="knows"><xsl:if test="self::despawn and not(@object = ($copied | $map-groups | $shaped)/ancestor-or-self::group/@name)">of what is there from the start</xsl:if></xsl:template>

  <xsl:template match="despawn" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="@object = ($map-groups | $shaped)/@name"><xsl:for-each select="($map-groups | $shaped)[@name = current()/@object]"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="'each'" /><xsl:with-param name="end" select="concat(' { despawn(', substring('*', 1, number(boolean(shape))), 'each); }')" /></xsl:apply-templates></xsl:for-each></xsl:when>
      <xsl:when test="@object"><xsl:for-each select="$copied[ancestor-or-self::group/@name = current()/@object]"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:text>despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();</xsl:text></xsl:for-each></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('despawn(', $thing, ');')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>

<?xml version="1.0" encoding="UTF-8"?>
<!-- chase.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 2, 2026 -->

<!-- <chase object>speed</chase> heads straight for the nearest of a list,
     or for a thing, at that speed, and turns a thing that turns to point
     the way it goes: wayToNearest(meteor, hamlets); none left, it goes on
     as it was. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: in a thing's or a squad's timer, after a grid or a thing, at a speed -->
  <xsl:template match="object/timers/timer/chase | game/objects/group/timers/timer/chase" mode="covers">
    <xsl:if test="@*[local-name() != 'object'] or * [not(self::value)] or not($grids[@name = current()/@object] | $things[@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;chase&gt; other than after a grid or a thing, at a speed'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="chase/@object" mode="covers" />

  <xsl:template match="chase" mode="do">
    <xsl:param name="self" />
    <xsl:param name="who" select="''" />
    <xsl:variable name="thing">
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="target"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$grids[@name = current()/@object] | $things[@name = current()/@object]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="speed"><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:text>const chased = </xsl:text>
    <xsl:choose>
      <xsl:when test="$grids[@name = current()/@object]">wayToNearest(</xsl:when>
      <xsl:otherwise>wayTo(</xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat($thing, ', ', $target, ');&#10;if (chased) {&#10;&#9;', $thing, '.velocity = { x: chased.x * ', $speed, ', y: chased.y * ', $speed, ' };&#10;')" />
    <xsl:if test="$self/heading and $headings-change">
      <xsl:value-of select="concat('&#9;', $thing, '.heading = headingOf(chased);&#10;')" />
    </xsl:if>
    <xsl:text>}</xsl:text>
  </xsl:template>
</xsl:stylesheet>

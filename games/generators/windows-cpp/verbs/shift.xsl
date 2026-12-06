<?xml version="1.0" encoding="UTF-8"?>
<!-- shift.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- <shift object="swarm"> moves a swarm and the places it flies home to:
     each one's home, and where it is unless it flies a path. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: a swarm, so far across or down, in a thing's timer -->
  <xsl:template match="object/timers/timer/shift" mode="covers" priority="2">
    <xsl:if test="not(@object = $swarms/@name) or @*[local-name() != 'object'] or not(x or y) or *[not(self::x or self::y)]">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;shift&gt; other than of a swarm'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="*/node()" mode="covers" />
  </xsl:template>

  <xsl:template match="shift" mode="do">
    <xsl:param name="self" />
    <xsl:variable name="swarm" select="$swarms[@name = current()/@object]" />
    <xsl:variable name="type"><xsl:call-template name="swarm-type"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="swarm-one"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="by">
      <xsl:text>{ </xsl:text>
      <xsl:choose>
        <xsl:when test="x"><xsl:call-template name="float-value"><xsl:with-param name="node" select="x" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise>0</xsl:otherwise>
      </xsl:choose>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="y"><xsl:call-template name="float-value"><xsl:with-param name="node" select="y" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:when>
        <xsl:otherwise>0</xsl:otherwise>
      </xsl:choose>
      <xsl:text> }</xsl:text>
    </xsl:variable>
    <xsl:value-of select="concat('for (', $type, '&amp; ', $one, ' : ')" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template>
    <xsl:value-of select="concat(') { ', $one, '.home += sf::Vector2f', $by, '; if (!', $one, '.path) { ', $one, '.position += sf::Vector2f', $by, '; } }')" />
  </xsl:template>
</xsl:stylesheet>

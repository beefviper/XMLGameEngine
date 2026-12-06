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
    <xsl:variable name="one"><xsl:call-template name="swarm-one"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="home">
      <xsl:for-each select="x | y">
        <xsl:value-of select="concat(' ', $one, '.home.', local-name(), ' += ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="there">
      <xsl:for-each select="x | y">
        <xsl:value-of select="concat(' ', $one, '.position.', local-name(), ' += ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="concat('for (const ', $one, ' of ')" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template>
    <xsl:value-of select="concat(') {', $home, ' if (!', $one, '.path) {', $there, ' } }')" />
  </xsl:template>
</xsl:stylesheet>

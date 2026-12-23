<?xml version="1.0" encoding="UTF-8"?>
<!-- set.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <inc>, <dec> and <set>: a number of a thing changed, one of its own (score) or
     where it is and how fast it goes (ball.velocity.x). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/inc | collision/dec | collision/set | action/inc | action/dec | action/set | input/inc | input/dec | input/set
      | condition/inc | condition/dec | condition/set | timer/inc | timer/dec | timer/set | inc/@variable | dec/@variable | set/@variable" mode="knows" />

  <xsl:template match="inc | dec | set" mode="do">
    <xsl:call-template name="live"><xsl:with-param name="text" select="@variable" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:when test="self::dec"> -= </xsl:when>
      <xsl:otherwise> = </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="node()"><xsl:apply-templates select="." mode="value" /></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

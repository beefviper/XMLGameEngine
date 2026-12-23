<?xml version="1.0" encoding="UTF-8"?>
<!-- inc.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <inc variable="..." />, <dec> and <set>: a number of an object changed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/inc | collision/dec | collision/set | condition/inc | condition/dec | condition/set
      | input/inc | input/dec | input/set" mode="knows">
    <xsl:choose>
      <xsl:when test="$objects[starts-with(current()/@variable, concat(@name, '.'))]" />
      <xsl:when test="ancestor::collision and ancestor::*[self::object or self::group][1]/variables/variable/@name = @variable" />
      <xsl:otherwise>of <xsl:value-of select="@variable" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="inc/@variable | dec/@variable | set/@variable" mode="knows" />

  <xsl:template match="inc | dec | set" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="contains(@variable, '.')"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$thing" />
        <xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="part"><xsl:with-param name="part" select="@variable" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:when test="self::dec"> -= </xsl:when>
      <xsl:otherwise> = </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="* or normalize-space(.) != ''"><xsl:apply-templates select="." mode="value" /></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

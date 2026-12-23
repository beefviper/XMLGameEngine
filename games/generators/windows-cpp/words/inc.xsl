<?xml version="1.0" encoding="UTF-8"?>
<!-- inc.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <inc variable="..." />, <dec> and <set>: a number of an object changed. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="inc | dec | set" mode="knows">
    <xsl:choose>
      <xsl:when test="@who and count(.. | $picking) = count($picking) and contains(' x y velocity.x velocity.y ', concat(' ', @variable, ' '))" />
      <xsl:when test="@who and @who != 'self'">of <xsl:value-of select="@who" /></xsl:when>
      <xsl:when test="@who and contains(' x y velocity.x velocity.y heading ', concat(' ', @variable, ' '))" />
      <xsl:when test="$objects[starts-with(current()/@variable, concat(@name, '.'))]" />
      <xsl:when test="(ancestor::collision or ancestor::action) and ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name = @variable" />
      <xsl:otherwise>of <xsl:value-of select="@variable" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="inc/@variable | dec/@variable | set/@variable" mode="knows" />
  <xsl:template match="inc/@who | dec/@who | set/@who" mode="knows" />

  <xsl:template match="inc | dec | set" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="contains(@variable, '.') and not(@who)"><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:when>
      <xsl:otherwise>
        <xsl:choose><xsl:when test="@who = 'others'">other</xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose>
        <xsl:call-template name="whose-part"><xsl:with-param name="part" select="@variable" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:when test="self::dec"> -= </xsl:when>
      <xsl:otherwise> = </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="* or normalize-space(.) != ''"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise>1</xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

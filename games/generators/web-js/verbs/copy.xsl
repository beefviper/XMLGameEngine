<?xml version="1.0" encoding="UTF-8"?>
<!-- copy.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <copy variable="dragonfly.score" into="best.score" />: one number into another. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/copy | action/copy | input/copy | condition/copy | timer/copy | then/copy | otherwise/copy | copy/@variable | copy/@into" mode="knows" />

  <xsl:template match="copy/@word" mode="knows"><xsl:if test="not($objects[@name = current()][words or entry or parent::group/words] and $objects[@name = current()/../@into][words or entry or parent::group/words])">of what has none</xsl:if></xsl:template>
  <!-- one thing's word to another -->
  <xsl:template match="copy[@word]" mode="do" priority="3">
    <xsl:apply-templates select="$objects[@name = current()/@into]" mode="called" /><xsl:text>.word = </xsl:text><xsl:apply-templates select="$objects[@name = current()/@word]" mode="called" /><xsl:text>.word;</xsl:text>
  </xsl:template>

  <!-- who="self": of the one the rule or the action is of -->
  <xsl:template match="copy/@who[. = 'self'][ancestor::collision or ancestor::action or ancestor::timer[ancestor::objects]]" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable/@name" />
    <xsl:if test="not(../@variable = $its and ../@into = $its)">of a number it does not have</xsl:if>
  </xsl:template>
  <xsl:template match="copy[@who = 'self']" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:value-of select="concat($it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@into" /></xsl:call-template>
    <xsl:value-of select="concat(' = ', $it, '.')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="copy" mode="do">
    <xsl:call-template name="live"><xsl:with-param name="text" select="@into" /></xsl:call-template>
    <xsl:text> = </xsl:text>
    <xsl:call-template name="live"><xsl:with-param name="text" select="@variable" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

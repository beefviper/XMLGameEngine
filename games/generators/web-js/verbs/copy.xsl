<?xml version="1.0" encoding="UTF-8"?>
<!-- copy.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <copy variable="dragonfly.score" into="best.score" />: one number into another. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="collision/copy | action/copy | input/copy | condition/copy | timer/copy | then/copy | otherwise/copy | copy/@variable | copy/@into" mode="knows" />

  <xsl:template match="copy" mode="do">
    <xsl:call-template name="live"><xsl:with-param name="text" select="@into" /></xsl:call-template>
    <xsl:text> = </xsl:text>
    <xsl:call-template name="live"><xsl:with-param name="text" select="@variable" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

<?xml version="1.0" encoding="UTF-8"?>
<!-- stop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stop />: still from then on, until something sets it going or it starts again. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="stop" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of one in a map</xsl:when>
      <xsl:when test="not(ancestor::object or ancestor::group)">of nothing</xsl:when>
      <xsl:when test="(ancestor::object | ancestor::group)/actions/action[move or thrust or turn or hop or climb or jump or swing]">of one that its keys move</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="stop" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.velocity = {};')" />
    <xsl:if test="(ancestor::object | ancestor::group)/acceleration"><xsl:value-of select="concat(' ', $thing, '.acceleration = {};')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>

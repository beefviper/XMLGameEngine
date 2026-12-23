<?xml version="1.0" encoding="UTF-8"?>
<!-- stop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stop />: a thing stands still until something sends it on. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/stop | timer/stop | condition/stop | then/stop | collision/stop | otherwise/stop" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:variable name="kinds-of" select="$movable[ancestor-or-self::*[generate-id() = generate-id($its)]]" />
    <xsl:choose>
      <xsl:when test="not(ancestor::objects)">of nothing that is there</xsl:when>
      <xsl:when test="$its//maze" />
      <xsl:when test="$kinds-of/ancestor-or-self::*/actions/action[@name = $inputs/trigger/@action][move or thrust or turn] or $kinds-of/ancestor-or-self::*[pull]">of what keys move, or something pulls</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="stop" mode="do"><xsl:param name="it" /><xsl:value-of select="concat('stop(', $it, ');')" /></xsl:template>

  <xsl:template match="stop" mode="function-of">
    <xsl:variable name="walking" select="//stop/ancestor::*[self::object or self::group][1][.//maze]" />
    <xsl:variable name="who"><xsl:choose><xsl:when test="$walking">walker</xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="concat('&#10;// A ', $who, ' stands still.&#10;function stop(', $who, ') {&#10;')" />
    <xsl:if test="$walking"><xsl:text>  walker.walk = undefined;&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat('  ', $who, '.velocityX = 0;&#10;  ', $who, '.velocityY = 0;&#10;')" />
    <xsl:if test="$accelerating and not($walking)"><xsl:text>  thing.accelerationX = 0;
  thing.accelerationY = 0;
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>

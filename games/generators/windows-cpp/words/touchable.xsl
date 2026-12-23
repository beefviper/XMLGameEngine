<?xml version="1.0" encoding="UTF-8"?>
<!-- touchable.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <untouchable />: a thing nothing meets, still drawn and moving, until
     <touchable /> or until it starts again; <off /> in its collisions: it starts so. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="untouched" select="//untouchable | //collisions/off" />
  <!-- the objects it may be so of -->
  <xsl:variable name="untouching" select="$objects[(. | ancestor::group)/*[self::collisions or self::actions or self::timers]//*[self::untouchable or self::off][not(@object)] or (. | ancestor::group)/@name = $untouched/@object]" />
  <xsl:template match="untouchable[not(* or @*)] | touchable[not(* or @*)]" mode="knows"><xsl:if test="ancestor::map or not(ancestor::object or ancestor::group)">of nothing that moves freely</xsl:if></xsl:template>
  <xsl:template match="collisions/off" mode="knows"><xsl:if test="ancestor::map">in a map</xsl:if></xsl:template>
  <!-- whether it starts so -->
  <xsl:template match="*" mode="touchable"><xsl:value-of select="not((. | ancestor::group)/collisions/off)" /></xsl:template>
  <xsl:template match="untouchable | touchable" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.touchable = ')" /><xsl:value-of select="boolean(self::touchable)" /><xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>

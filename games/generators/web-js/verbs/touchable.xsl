<?xml version="1.0" encoding="UTF-8"?>
<!-- touchable.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <untouchable />: a thing nothing meets, still drawn and going, until
     <touchable /> or until it starts again. One with <off /> starts so. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="untouchable[not(* or @*)] | touchable[not(* or @*)]" mode="knows">
    <xsl:if test="ancestor::map or not(ancestor::objects)">of nothing it can find</xsl:if>
  </xsl:template>
  <xsl:template match="timer/touchable[@object] | timer/untouchable[@object] | action/touchable[@object] | action/untouchable[@object] | input/touchable[@object] | input/untouchable[@object] | condition/touchable[@object] | condition/untouchable[@object] | touchable/@object | untouchable/@object" mode="knows">
    <xsl:if test="not($kinds/ancestor-or-self::*/@name = (self::* | self::node()[not(self::*)]/..)/@object)">of nothing it can find</xsl:if>
  </xsl:template>
  <xsl:template match="collisions/off" mode="knows" />

  <xsl:variable name="untouched" select="$kinds[ancestor-or-self::*[self::object or self::group][.//untouchable[not(@object)] or .//touchable[not(@object)] or collisions/off or @name = (//touchable | //untouchable)/@object]]" />

  <xsl:template match="untouchable | touchable" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="named" select="($kinds | $families)[@name = current()/@object]" />
    <xsl:variable name="one">
      <xsl:choose>
        <xsl:when test="$named/self::group"><xsl:apply-templates select="$named" mode="one" /></xsl:when>
        <xsl:when test="$named"><xsl:apply-templates select="$named" mode="called" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$named/self::group"><xsl:value-of select="concat('for (const ', $one, ' of ')" /><xsl:apply-templates select="$named" mode="called" /><xsl:text>) </xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="self::touchable and $newcomers"><xsl:value-of select="concat('makeTouchable(', $one, ');')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($one, '.touchable = ', boolean(self::touchable), ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="touchable" mode="function-of">
    <xsl:if test="$newcomers"><xsl:text>
// Met again from now on, first by what it stands in.
function makeTouchable(thing) {
  thing.touchable = true;
  newcomers.add(thing);
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
